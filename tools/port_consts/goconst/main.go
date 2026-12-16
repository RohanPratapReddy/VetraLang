// goconst prints, as JSON, the values of the named constants of Go packages, evaluated by go/types from the sources
// in GOROOT and the module cache. Input on stdin: {"import/path": ["Name", ...]}. Nothing is downloaded.
package main

import (
	"encoding/json"
	"go/ast"
	"go/build"
	"go/constant"
	"go/parser"
	"go/token"
	"go/types"
	"os"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
	"unicode"
)

var (
	fset  = token.NewFileSet()
	done  = map[string]*types.Package{}
	cache string
)

// escaped is the module cache spelling of a path: an upper case letter is written "!" and its lower case.
func escaped(p string) string {
	var b strings.Builder
	for _, r := range p {
		if unicode.IsUpper(r) {
			b.WriteByte('!')
			r = unicode.ToLower(r)
		}
		b.WriteRune(r)
	}
	return b.String()
}

func versionLess(a, b string) bool {
	x := strings.FieldsFunc(a, func(r rune) bool { return r == '.' || r == '-' || r == '+' })
	y := strings.FieldsFunc(b, func(r rune) bool { return r == '.' || r == '-' || r == '+' })
	for i := 0; i < len(x) && i < len(y); i++ {
		m, e1 := strconv.Atoi(strings.TrimPrefix(x[i], "v"))
		n, e2 := strconv.Atoi(strings.TrimPrefix(y[i], "v"))
		if e1 == nil && e2 == nil && m != n {
			return m < n
		}
		if (e1 != nil || e2 != nil) && x[i] != y[i] {
			return x[i] < y[i]
		}
	}
	return len(x) < len(y)
}

// directory finds the sources of an import path: the standard library, else the newest cached module that holds it.
func directory(path string) string {
	std := filepath.Join(build.Default.GOROOT, "src", path)
	if isDir(std) {
		return std
	}
	vendored := filepath.Join(build.Default.GOROOT, "src", "vendor", path)
	parts := strings.Split(path, "/")
	for n := len(parts); n > 0; n-- {
		found, _ := filepath.Glob(filepath.Join(cache, escaped(strings.Join(parts[:n], "/"))+"@v*"))
		sort.Slice(found, func(i, j int) bool {
			return versionLess(found[j][strings.LastIndex(found[j], "@"):], found[i][strings.LastIndex(found[i], "@"):])
		})
		for _, root := range found {
			dir := filepath.Join(root, filepath.Join(parts[n:]...))
			if isDir(dir) {
				return dir
			}
		}
	}
	if isDir(vendored) {
		return vendored
	}
	return ""
}

func isDir(p string) bool {
	s, err := os.Stat(p)
	return err == nil && s.IsDir()
}

type source struct{}

func (source) Import(path string) (*types.Package, error) {
	if path == "unsafe" {
		return types.Unsafe, nil
	}
	if p, ok := done[path]; ok {
		return p, nil
	}
	empty := types.NewPackage(path, path[strings.LastIndex(path, "/")+1:])
	done[path] = empty
	dir := directory(path)
	if dir == "" {
		return empty, nil
	}
	info, err := build.Default.ImportDir(dir, 0)
	if err != nil && len(info.GoFiles) == 0 {
		return empty, nil
	}
	var files []*ast.File
	for _, name := range append(info.GoFiles, info.CgoFiles...) {
		f, err := parser.ParseFile(fset, filepath.Join(dir, name), nil, parser.SkipObjectResolution)
		if err == nil {
			files = append(files, f)
		}
	}
	conf := types.Config{Importer: source{}, IgnoreFuncBodies: true, FakeImportC: true, Error: func(error) {}}
	pkg, _ := conf.Check(path, fset, files, nil)
	if pkg != nil {
		done[path] = pkg
		return pkg, nil
	}
	return empty, nil
}

func main() {
	cache = os.Getenv("GOMODCACHE")
	build.Default.CgoEnabled = false
	var want map[string][]string
	if err := json.NewDecoder(os.Stdin).Decode(&want); err != nil {
		panic(err)
	}
	out := map[string]map[string][2]any{}
	for path, names := range want {
		pkg, _ := source{}.Import(path)
		for _, name := range names {
			c, ok := pkg.Scope().Lookup(name).(*types.Const)
			if !ok || !c.Exported() {
				continue
			}
			v := c.Val()
			var entry [2]any
			basic, _ := c.Type().Underlying().(*types.Basic)
			switch {
			case v.Kind() == constant.Bool:
				entry = [2]any{"bool", constant.BoolVal(v)}
			case v.Kind() == constant.String:
				entry = [2]any{"str", constant.StringVal(v)}
			case basic != nil && basic.Info()&types.IsFloat != 0:
				f, _ := constant.Float64Val(v)
				entry = [2]any{"float", f}
			case v.Kind() == constant.Int:
				entry = [2]any{"int", v.ExactString()}
			case v.Kind() == constant.Float:
				f, _ := constant.Float64Val(v)
				entry = [2]any{"float", f}
			default:
				continue
			}
			if out[path] == nil {
				out[path] = map[string][2]any{}
			}
			out[path][name] = entry
		}
	}
	json.NewEncoder(os.Stdout).Encode(out)
}
