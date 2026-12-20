/* An OpenSSL QUIC client for quic_echo_check.py: client CA PORT SIZE STREAMS ROUNDS. Each round resumes the session of the one before, writes SIZE bytes
 * on STREAMS streams, and compares the echo. Prints "round=N ok resumed=N". */
#include <openssl/ssl.h>
#include <openssl/err.h>
#include <arpa/inet.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>

static SSL_SESSION *saved;
static int keep(SSL *s, SSL_SESSION *session) { (void)s; if (saved) SSL_SESSION_free(saved); saved = session; return 1; }
static void die(const char *what) { printf("error=%s\n", what); ERR_print_errors_fp(stdout); exit(1); }

int main(int argc, char **argv) {
    if (argc != 6) return 2;
    int port = atoi(argv[2]);
    size_t size = strtoul(argv[3], 0, 10);
    int streams = atoi(argv[4]), rounds = atoi(argv[5]);
    SSL_CTX *ctx = SSL_CTX_new(OSSL_QUIC_client_method());
    if (!SSL_CTX_load_verify_locations(ctx, argv[1], 0)) die("ca");
    SSL_CTX_set_verify(ctx, SSL_VERIFY_PEER, 0);
    SSL_CTX_set_session_cache_mode(ctx, SSL_SESS_CACHE_CLIENT | SSL_SESS_CACHE_NO_INTERNAL_STORE);
    SSL_CTX_sess_set_new_cb(ctx, keep);
    for (int round = 0; round < rounds; round++) {
        SSL *ssl = SSL_new(ctx);
        int fd = socket(AF_INET, SOCK_DGRAM, 0);
        struct sockaddr_in to = {0};
        to.sin_family = AF_INET; to.sin_port = htons(port); to.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
        if (connect(fd, (struct sockaddr *)&to, sizeof to)) die("connect socket");
        BIO_socket_nbio(fd, 1);
        BIO *bio = BIO_new(BIO_s_datagram());
        BIO_set_fd(bio, fd, BIO_CLOSE);
        SSL_set_bio(ssl, bio, bio);
        static const unsigned char alpn[] = {4, 'e', 'c', 'h', 'o'};
        SSL_set_alpn_protos(ssl, alpn, sizeof alpn);
        SSL_set_tlsext_host_name(ssl, "localhost");
        SSL_set1_host(ssl, "localhost");
        BIO_ADDR *peer = BIO_ADDR_new();
        BIO_ADDR_rawmake(peer, AF_INET, &to.sin_addr, 4, to.sin_port);
        SSL_set1_initial_peer_addr(ssl, peer);
        BIO_ADDR_free(peer);
        SSL_set_default_stream_mode(ssl, SSL_DEFAULT_STREAM_MODE_NONE);
        if (saved) SSL_set_session(ssl, saved);
        alarm(30);
        if (SSL_connect(ssl) != 1) die("handshake");
        unsigned char *out = malloc(size + 1), *in = malloc(size + 1);
        SSL *s[64];
        for (int k = 0; k < streams; k++) {
            s[k] = SSL_new_stream(ssl, 0);
            if (!s[k]) die("stream");
        }
        /* one stream at a time: the echo is read while the rest is written */
        for (int k = 0; k < streams; k++) {
            for (size_t j = 0; j < size; j++) out[j] = (unsigned char)((j * 7 + k + round) % 256);
            size_t sent = 0, got = 0, n;
            int concluded = 0, ended = 0;
            SSL_set_blocking_mode(s[k], 0);
            while (!ended) {
                int moved = 0;
                if (sent < size) { if (SSL_write_ex(s[k], out + sent, size - sent, &n)) { sent += n; moved = 1; } }
                else if (!concluded) { SSL_stream_conclude(s[k], 0); concluded = 1; }
                if (SSL_read_ex(s[k], in + got, size + 1 - got, &n)) { got += n; moved = 1; }
                else if (SSL_get_error(s[k], 0) == SSL_ERROR_ZERO_RETURN) ended = 1;
                else if (SSL_get_error(s[k], 0) != SSL_ERROR_WANT_READ) die("read");
                if (!moved) { SSL_handle_events(ssl); usleep(200); }
            }
            if (got != size || memcmp(in, out, size)) die("echo differs");
        }
        printf("round=%d ok resumed=%d\n", round, SSL_session_reused(ssl));
        fflush(stdout);
        for (int k = 0; k < streams; k++) SSL_free(s[k]);
        SSL_set_blocking_mode(ssl, 1);
        SSL_shutdown(ssl);
        SSL_free(ssl);
        free(out); free(in);
    }
    return 0;
}
