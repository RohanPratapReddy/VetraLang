import java.io.*;
import java.lang.reflect.*;
import java.util.*;

/** Prints JSON {unit: {name: [type, value]}} for static final fields and enum constants of the JDK.
 *  Input: one "unit<TAB>Class.member" per line. An enum constant's value is its ordinal.
 *  usage: java tools/port_consts/JavaConst.java < want.txt */
public class JavaConst {
    static String quote(String s) {
        StringBuilder b = new StringBuilder("\"");
        for (char c : s.toCharArray()) {
            if (c == '"' || c == '\\') b.append('\\').append(c);
            else if (c < 32 || c > 126) b.append(String.format("\\u%04x", (int) c));
            else b.append(c);
        }
        return b.append('"').toString();
    }

    static Class<?> find(String unit, String[] parts) {
        for (int n = parts.length; n > 0; n--) {
            try {
                return Class.forName(unit + "." + String.join("$", Arrays.copyOf(parts, n)), true, ClassLoader.getPlatformClassLoader());
            } catch (Throwable ignored) { }
        }
        return null;
    }

    public static void main(String[] args) throws IOException {
        BufferedReader in = new BufferedReader(new InputStreamReader(System.in));
        Map<String, List<String>> out = new TreeMap<>();
        for (String line; (line = in.readLine()) != null; ) {
            String[] row = line.split("\t");
            if (row.length != 2) continue;
            String[] parts = row[1].split("\\.");
            if (parts.length < 2) continue;
            Class<?> type = find(row[0], Arrays.copyOf(parts, parts.length - 1));
            if (type == null) continue;
            try {
                Field f = type.getField(parts[parts.length - 1]);
                if (!Modifier.isStatic(f.getModifiers()) || !Modifier.isFinal(f.getModifiers())) continue;
                Object v = f.get(null);
                String entry = null;
                if (v instanceof Boolean) entry = "[\"bool\"," + v + "]";
                else if (v instanceof Byte || v instanceof Short || v instanceof Integer || v instanceof Long) entry = "[\"int\",\"" + v + "\"]";
                else if (v instanceof Character) entry = "[\"int\",\"" + (int) (Character) v + "\"]";
                else if (v instanceof Float || v instanceof Double) {
                    double d = ((Number) v).doubleValue();
                    if (Double.isFinite(d)) entry = "[\"float\"," + d + "]";
                } else if (v instanceof String) entry = "[\"str\"," + quote((String) v) + "]";
                else if (v instanceof Enum) entry = "[\"int\",\"" + ((Enum<?>) v).ordinal() + "\"]";
                if (entry != null) out.computeIfAbsent(row[0], k -> new ArrayList<>()).add(quote(row[1]) + ":" + entry);
            } catch (Throwable ignored) { }
        }
        StringJoiner all = new StringJoiner(",", "{", "}");
        out.forEach((unit, entries) -> all.add(quote(unit) + ":{" + String.join(",", entries) + "}"));
        System.out.println(all);
    }
}
