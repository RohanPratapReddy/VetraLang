/* http_h3_server.c CERT KEY [noretry]: an HTTP/3 server on OpenSSL's QUIC (3.5 or later), the independent peer of http_h3_test.vtra.
   Prints its UDP port; one connection at a time. Without "noretry" OpenSSL validates the client's address with a Retry packet first. */
#include <arpa/inet.h>
#include <netinet/in.h>
#include <openssl/err.h>
#include <openssl/quic.h>
#include <openssl/ssl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static unsigned char request[1 << 23], body[1 << 23], big[3000000];
static int goaways;

static int alpn(SSL *s, const unsigned char **out, unsigned char *outlen, const unsigned char *in, unsigned int inlen, void *arg) {
    if (SSL_select_next_proto((unsigned char **)out, outlen, (const unsigned char *)"\x02h3", 3, in, inlen) != OPENSSL_NPN_NEGOTIATED)
        return SSL_TLSEXT_ERR_ALERT_FATAL;
    return SSL_TLSEXT_ERR_OK;
}
static size_t varint(unsigned char *o, unsigned long long v) {
    int n = v >= 1073741824 ? 8 : v >= 16384 ? 4 : v >= 64 ? 2 : 1, i;
    for (i = 0; i < n; i++) o[i] = (unsigned char)(v >> (8 * (n - 1 - i)));
    o[0] |= n == 8 ? 0xC0 : n == 4 ? 0x80 : n == 2 ? 0x40 : 0;
    return n;
}
static unsigned long long get_varint(const unsigned char *d, size_t *at) {
    int n = 1 << (d[*at] >> 6), i;
    unsigned long long v = d[*at] & 63;
    for (i = 1; i < n; i++) v = v * 256 + d[*at + i];
    *at += n;
    return v;
}
static unsigned long long prefix_int(const unsigned char *d, size_t *at, int bits) {
    unsigned long long max = (1u << bits) - 1, v = d[(*at)++] & max;
    int shift = 0;
    if (v == max) {
        do { v += (unsigned long long)(d[*at] & 127) << shift; shift += 7; } while (d[(*at)++] & 128);
    }
    return v;
}
static int send_all(SSL *s, const void *p, size_t n) {
    size_t done = 0, w;
    while (done < n) {
        if (!SSL_write_ex(s, (const char *)p + done, n - done, &w)) return 0;
        done += w;
    }
    return 1;
}
static void frame(SSL *s, int type, const void *p, size_t n) {
    unsigned char head[16];
    size_t h = varint(head, type);
    h += varint(head + h, n);
    send_all(s, head, h);
    send_all(s, p, n);
}
static size_t literal(unsigned char *o, const char *name, const char *value) {
    size_t n = strlen(name), v = strlen(value), at = 0;
    if (n < 7) o[at++] = 0x20 | n; else { o[at++] = 0x27; o[at++] = n - 7; }
    memcpy(o + at, name, n); at += n;
    if (v < 127) o[at++] = v; else { o[at++] = 127; o[at++] = v - 127; }
    memcpy(o + at, value, v);
    return at + v;
}
static void headers(SSL *s, int status_index, const char *x) {
    unsigned char sec[600];
    size_t n = 0;
    sec[n++] = 0; sec[n++] = 0;
    sec[n++] = 0xC0 | status_index;
    if (x) n += literal(sec + n, "x-test", x);
    frame(s, 1, sec, n);
}

/* reads one request; 0 when the stream or the connection failed */
static int serve(SSL *conn, SSL *control, SSL *s, SSL **peers, int npeers) {
    size_t have = 0, at = 0, got, bl = 0;
    char method[16] = "GET", path[256] = "/", client[64] = "-", priority[64] = "-", x[128];
    unsigned long long id = SSL_get_stream_id(s);
    int early = 0;
    for (;;) {
        if (!SSL_read_ex(s, request + have, sizeof(request) - have, &got)) {
            if (SSL_get_error(s, 0) != SSL_ERROR_ZERO_RETURN) return 0;
            break;
        }
        have += got;
        /* answer a request for /early-answer as soon as its headers are here */
        if (have > 8 && memmem(request, have < 200 ? have : 200, "/early-answer", 13)) { early = 1; break; }
    }
    while (at < have) {
        unsigned long long type = get_varint(request, &at), size = get_varint(request, &at);
        size_t end = at + size;
        if (type == 0) { if (end > have) end = have; memcpy(body + bl, request + at, end - at); bl += end - at; }
        if (type == 1) {
            size_t p = at + 2;
            while (p < end) {
                unsigned char first = request[p];
                unsigned long long index, vl;
                char name[256] = "", value[512] = "";
                if (first & 0x80) {
                    index = prefix_int(request, &p, 6);
                    if (index == 17) strcpy(method, "GET");
                    if (index == 20) strcpy(method, "POST");
                    if (index == 1) strcpy(path, "/");
                    continue;
                }
                if (first & 0x40) {
                    index = prefix_int(request, &p, 4);
                    if (index == 1) strcpy(name, ":path");
                    if (index == 15) strcpy(name, ":method");
                } else {
                    vl = prefix_int(request, &p, 3);
                    memcpy(name, request + p, vl < 255 ? vl : 255); p += vl;
                }
                vl = prefix_int(request, &p, 7);
                memcpy(value, request + p, vl < 511 ? vl : 511); p += vl;
                if (!strcmp(name, ":path")) snprintf(path, sizeof(path), "%.255s", value);
                if (!strcmp(name, ":method")) snprintf(method, sizeof(method), "%.15s", value);
                if (!strcmp(name, "x-client")) snprintf(client, sizeof(client), "%.63s", value);
                if (!strcmp(name, "priority")) snprintf(priority, sizeof(priority), "%.63s", value);
            }
        }
        at = end;
    }
    snprintf(x, sizeof(x), "%s %s", method, client);
    if (early) {
        static const unsigned char refuse[] = {0, 0, 0xFF, 68 - 63, 0x26, 'x', '-', 't', 'e', 's', 't', 2, 'n', 'o'};
        frame(s, 1, refuse, sizeof(refuse));
        frame(s, 0, "refused", 7);
        SSL_stream_conclude(s, 0);
        return 1;
    }
    if (!strcmp(path, "/goaway") && goaways++ == 0) {
        unsigned char f[16];
        size_t n = 0;
        f[n++] = 7; n += varint(f + n + 1, id); f[1] = n - 1; n++;
        send_all(control, f, n);
        SSL_STREAM_RESET_ARGS rejected = {0x10b};
        SSL_stream_reset(s, &rejected, sizeof(rejected));
        return 1;
    }
    if (!strcmp(path, "/reset")) { SSL_STREAM_RESET_ARGS a = {0x102}; SSL_stream_reset(s, &a, sizeof(a)); return 1; }
    if (!strcmp(path, "/priority")) {
        /* the request header, and the PRIORITY_UPDATE found on the client's control stream */
        static unsigned char ctl[4096];
        char update[80] = "-", out[200];
        size_t n = 0, p, r;
        int i;
        for (i = 0; i < npeers && strcmp(update, "-") == 0; i++) {
            SSL_set_blocking_mode(peers[i], 0);
            n = 0;
            while (n < sizeof(ctl) && SSL_read_ex(peers[i], ctl + n, sizeof(ctl) - n, &r)) n += r;
            if (n == 0 || ctl[0] != 0) continue;
            for (p = 1; p < n;) {
                unsigned long long type = get_varint(ctl, &p), size = get_varint(ctl, &p);
                size_t q = p;
                if (type == 0xF0700) {
                    unsigned long long element = get_varint(ctl, &q);
                    snprintf(update, sizeof(update), "%s:%.*s", element == id ? "this" : "other", (int)(p + size - q), ctl + q);
                }
                p += size;
            }
        }
        headers(s, 25, x);
        frame(s, 0, out, snprintf(out, sizeof(out), "header=%s update=%s", priority, update));
    } else if (!strcmp(path, "/huff")) {
        static const unsigned char sec[] = {0, 0, 0xD9, 0x26, 'x', '-', 't', 'e', 's', 't', 0x8c,
            0xf1, 0xe3, 0xc2, 0xe5, 0xf2, 0x3a, 0x6b, 0xa0, 0xab, 0x90, 0xf4, 0xff, 0x5f, 0x4d, 2, 'c', 's'};
        frame(s, 1, sec, sizeof(sec));
        frame(s, 0, "huffman", 7);
    } else if (!strcmp(path, "/interim")) {
        headers(s, 24, NULL);
        headers(s, 25, x);
        frame(s, 0, "after early hints", 17);
    } else if (!strcmp(path, "/trailers")) {
        unsigned char sec[64];
        size_t n = 2;
        headers(s, 25, x);
        frame(s, 0, "with ", 5);
        frame(s, 33, "unknown", 7);
        frame(s, 0, "trailers", 8);
        sec[0] = sec[1] = 0;
        n += literal(sec + n, "x-sum", "done");
        frame(s, 1, sec, n);
    } else if (!strcmp(path, "/big") || !strcmp(path, "/update")) {
        headers(s, 25, x);
        frame(s, 0, big, sizeof(big) / 2);
        if (!strcmp(path, "/update")) SSL_key_update(conn, SSL_KEY_UPDATE_REQUESTED);
        frame(s, 0, big + sizeof(big) / 2, sizeof(big) - sizeof(big) / 2);
    } else {
        headers(s, 25, x);
        if (bl) frame(s, 0, body, bl);
        else {
            char hello[300];
            int n = snprintf(hello, sizeof(hello), "hello %s", path);
            frame(s, 0, hello, n);
        }
    }
    SSL_stream_conclude(s, 0);
    return 1;
}

int main(int argc, char **argv) {
    SSL_CTX *ctx = SSL_CTX_new(OSSL_QUIC_server_method());
    struct sockaddr_in a = {0};
    socklen_t al = sizeof(a);
    int fd = socket(AF_INET, SOCK_DGRAM, 0), i;
    SSL *listener;
    for (i = 0; i < (int)sizeof(big); i++) big[i] = (unsigned char)(i * 13 + 5);
    if (!ctx || SSL_CTX_use_certificate_chain_file(ctx, argv[1]) != 1 || SSL_CTX_use_PrivateKey_file(ctx, argv[2], SSL_FILETYPE_PEM) != 1) return 2;
    SSL_CTX_set_alpn_select_cb(ctx, alpn, NULL);
    a.sin_family = AF_INET;
    a.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    if (bind(fd, (struct sockaddr *)&a, sizeof(a)) || getsockname(fd, (struct sockaddr *)&a, &al)) return 3;
    listener = SSL_new_listener(ctx, argc > 3 ? SSL_LISTENER_FLAG_NO_VALIDATE : 0);
    if (!listener || !SSL_set_fd(listener, fd) || !SSL_listen(listener)) return 4;
    printf("%d\n", ntohs(a.sin_port));
    fflush(stdout);
    for (;;) {
        SSL *conn = SSL_accept_connection(listener, 0), *control, *s, *peers[16];
        int n = 0;
        if (!conn) continue;
        SSL_set_default_stream_mode(conn, SSL_DEFAULT_STREAM_MODE_NONE);
        SSL_set_incoming_stream_policy(conn, SSL_INCOMING_STREAM_POLICY_ACCEPT, 0);
        control = SSL_new_stream(conn, SSL_STREAM_FLAG_UNI);
        if (control) send_all(control, "\x00\x04\x00", 3);
        while (control && (s = SSL_accept_stream(conn, 0))) {
            if (SSL_get_stream_type(s) != SSL_STREAM_TYPE_BIDI) { if (n < 16) peers[n++] = s; continue; }
            serve(conn, control, s, peers, n);
            SSL_free(s);
        }
        while (n > 0) SSL_free(peers[--n]);
        SSL_free(control);
        SSL_free(conn);
    }
}
