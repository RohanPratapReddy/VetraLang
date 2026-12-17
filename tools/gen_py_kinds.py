import ast,sys
skip=set("Load Store Del And Or Add Sub Mult MatMult Div Mod Pow LShift RShift BitOr BitXor BitAnd FloorDiv Invert Not UAdd USub Eq NotEq Lt LtE Gt GtE Is IsNot In NotIn Num Str Bytes NameConstant Ellipsis Index ExtSlice Suite Param AugLoad AugStore TypeIgnore FunctionType Interactive slice".split())
absn=('AST','mod','stmt','expr','excepthandler','pattern','type_param','expr_context','boolop','operator','unaryop','cmpop')
names=[]
for n in dir(ast):
    c=getattr(ast,n)
    if isinstance(c,type) and issubclass(c,ast.AST) and n not in skip and n not in absn and hasattr(c,'_fields') and (n[0].isupper() or n in ('arguments','comprehension','arg','keyword','alias','withitem','match_case')) and c.__module__=='ast':
        names.append(n)
names.sort(key=lambda s:s.lower())
o=["$lang: 6;",
"# py_kinds.vtra : node kinds of the Python syntax tree and their fields. Generated from the ast module of CPython 3.14 by tools gen_kinds.py:",
"#   one constant PYK_<NAME> per kind, the kind name, the field count and the field names in the order of ast.<Kind>._fields.",
""]
for i,n in enumerate(names): o.append(f"$const: uint64 PYK_{n.upper()} <- {i};")
o.append(f"$const: uint64 PYK_COUNT <- {len(names)};")
o.append("")
o.append("$fn: py_kind_name(k: uint64) -> str {")
for i,n in enumerate(names): o.append(f'    $if (k == {i}) {{ $ret "{n}"; }}')
o.append('    $ret "";\n}')
o.append("$fn: py_kind_nfields(k: uint64) -> uint64 {")
for i,n in enumerate(names): o.append(f'    $if (k == {i}) {{ $ret {len(getattr(ast,n)._fields)}; }}')
o.append('    $ret 0;\n}')
o.append("$fn: py_field_name(k: uint64, i: uint64) -> str {")
for ki,n in enumerate(names):
    for fi,f in enumerate(getattr(ast,n)._fields):
        o.append(f'    $if (k == {ki} && i == {fi}) {{ $ret "{f}"; }}')
o.append('    $ret "";\n}')
o.append('# 0 a node, a scalar or an absent value, 1 a list of nodes, 2 a list of identifier strings, 3 a list of comparison operators')
o.append('$fn: py_field_kind(k: uint64, i: uint64) -> uint64 {')
for ki,n in enumerate(names):
    for fi,f in enumerate(getattr(ast,n)._fields):
        ty=str(getattr(ast,n)._field_types[f])
        c=0
        if ty.startswith('list['):
            c=2 if ty=='list[str]' else 3 if ty=='list[ast.cmpop]' else 1
        if c: o.append(f'    $if (k == {ki} && i == {fi}) {{ $ret {c}; }}')
o.append('    $ret 0;\n}')
open(sys.argv[1],'w').write("\n".join(o)+"\n")
print(len(names))
