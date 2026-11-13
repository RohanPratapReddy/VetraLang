# NAMESPACE

- **NOTE**: Semicolons (`;`) at line endings are optional (`EOL` segments balanced statements across compiler/interpreter/debugger), though explicit `;` remains Vetra's best practice ([constants,notations-and-operators.md](constants,notations-and-operators.md)). Furthermore, with Phase-0 **`__par_dep__ <- "on"`** (2 pseudo-parallel-concurrent $\Delta$-offset workers), `$fn`, `$cls`, `$struct`, `$trait`, `$enum`, `$stmac`, and containers may appear in **any top-to-bottom source order** without forward-declaration failures—though placing **independent declarations at the top and dependent declarations at the bottom remains strongly recommended as Best Practice** ([compilation-engine.md](../engines/compilation-engine.md)).

## 1. Defining a namespace

- **NOTE**: Namespace will always be defined at the top the code just after the imports.
- It can be defined as a standalone resource struct or bound explicitly to a resource configuration:

```vetra
# Method A: Top-level header namespace struct
$struct: ($name <- "{Namespace_Name}"; $type::$env:$res){
    $pu: {$type: "cpu";};
    $mem: {$type: "cpu"; $size: "1 GB";};
    $store: {$type: ""; $size: "20 GB";};
}

# Method B: Defining resource struct and binding via $use:$resource
$struct: $name <- "R1"{
    $type: $env:$resource;
    $pu: {$type: "cpu";};
    $mem: {$type: "cpu"; $size: "1 GB";};
    $store: {$type: ""; $size: "20 GB";};
}

$namespace: $name <- "test_env"{
    $use:$resource <- $struct:R1;
}
```

- **NOTE**: that these `pu`, `mem`, `store` are unique dtypes so they need `$` before them to define them and this struct is exception to define namespaces only and they cannot be used anywhere else or else language will throw error.

## 2. Namespace propagation and toggling

- **NOTE**: Namespaces will always propagate when imported and needs to be toggled off by:

```vetra
@namespace:$default    # or

@namespace:$std    # to toggle off and set to standard namespace or

@namespace: "{New_Namespace_Name}"    # for overload the namespace
```

## 3. Defining elements within a namespace

- **NOTE**: The top-level namespace defined at the header of the file applies implicitly to all definitions within that file.
- Alternatively, individual elements can be explicitly scoped to a specific namespace upon creation by prefixing with `@namespace`:

```vetra
# Scoping a struct to a namespace
@namespace: "{Namespace_Name}"
$struct:$name <- "{Struct_Name}"{
    int8 x1;
    float8 x2;
}

# Scoping a function to a namespace
@namespace: "{Namespace_Name}"
$fn: $name <- "{Function_Name}"(*args, **kwargs){
    $ret value;
}

# Scoping a class to a namespace
@namespace: "{Namespace_Name}"
$cls:$name <- "{Class_Name}"{
    $mtd:$init(*args, **kwargs){
        # init body
    }
}
```

## 4. Cross-namespace access and calling

- **NOTE**: Elements defined under a different namespace can be accessed or called using the scope resolution operator `::`:

```vetra
# Calling a function from another namespace
out = "{Namespace_Name}"::"{Function_Name}"(*args, **kwargs)   # or
out = $fn:"{Namespace_Name}::{Function_Name}"(*args, **kwargs)

# Instantiating a struct from another namespace
s_out = $struct: "{Namespace_Name}::{Struct_Name}"(1, 2.0)   # or
s_out = "{Namespace_Name}"::"{Struct_Name}"(1, 2.0)

# Instantiating a class from another namespace
obj = $obj:new::"{object_name}" <- $cls:$name::"{Namespace_Name}::{Class_Name}"(*args, **kwargs)   # or
obj = "{Namespace_Name}"::"{Class_Name}"(*args, **kwargs)
```

# STRUCT

- **NOTE**: use `$` only when building struct for first time and `@` for modifying that struct.

## 1. Building a struct for first time

```vetra
# Standard data struct
$struct:$name <- "{Struct_Name}"{
    int8 x1;
    float8 x2;
    cmplx32 x3;
}

# Resource struct (used for hardware/environment definitions)
$struct: $name <- "{Resource_Struct_Name}"{
    $type: $env:$resource;
    $pu: {$type: "cpu"; $cores: 8; $threads: 16;};
    $mem: {$type: "cpu"; $size: "16 GB";};
    $store: {$type: "nvme"; $size: "512 GB";};
}
```

- **NOTE**: the dtypes: `pu`, `mem`, `store` are resource types and are forbidden to use anywhere other than to define in namespaces and resource structs.

## 2. Modifying a struct

### a. Adding

```vetra
@struct:"{Struct_Name}".add{
    str{100} x4;
    char[100] x7;
}
```

### b. Modifying

```vetra
@struct:"{Struct_Name}".chg{
    x1.$dtype:set(int32); # for changing dtype
    x2.$qty <- 1000; # for changing array size
}
```

### c. Deletion

```vetra
@struct: "{Struct_Name}".rm{
    x3;
    x7;
}
```

### d. Doing modification

```vetra
@struct: "{Struct_Name}"
{
    $vars: (int8:x1, float16:x2, char{100}:x3, cmplx32:x4, int:x7); # write the modified struct variables here
}
```

### e. with overload

```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@struct: "{Struct_Name}"
{
    $vars: (int8:x1, float16:x2, char{100}:x3, cmplx32:x4, int:x7); # write the modified struct variables here
}
```

### f. with namespace

```vetra
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@struct: "{Struct_Name}"
{
    $vars: (int8:x1, float16:x2, char{100}:x3, cmplx32:x4, int:x7); # write the modified struct variables here
}
```

## 3. Instantiating a struct

### a. Creating a struct instance

```vetra
out = $struct: "{Struct_Name}"(1, 3.456, 'avc', c'8+9j', 123456789) # instantiating with positional values or
out = $struct: "{Struct_Name}"(x1 <- 1, x2 <- 3.456, x3 <- 'avc') # instantiating with named arguments or
out = $struct: "{Struct_Name}" # instantiating without values

# Instantiating overloaded versions
out_v1 = $struct: "{Struct_Name}."0.0.1"(1, 3.456)
```

### b. Updating a struct instance

```vetra
# for updating
out <- out.x1(2); #  or
out.x1 <- 2;  # or
out.chg({x1:2})

# for adding
out <- out.add(cmplx32:x10 <- c'1+j') # or
out.add(cmplx32:x10 <- c'1+j')

# for removal
out <- out.rm(x7) # or
out.rm(x7)
```

### c. Reading and accessing struct fields

```vetra
# direct field access
val1 = out.x1;  # or
val2 = out.x2;

# key-based access
val3 = out["x3"];

# inspecting struct metadata or keys
field_names = out.$keys;
field_types = out.$dtypes;

# unpacking struct values
(*values) = out;   # unpack all field values into a tuple or
{*kvs} = out;      # unpack into dictionary/key-value pairs
```

# FUNCTIONS

- **NOTE**: use `$` only when building function for first time and `@` for modifying that function.
- **NOTE**: Engine-only Phase-0 dunder variables (`__xxx__`) are strictly forbidden inside `$fn` and routines with zero exceptions (`E0801`); see [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md).

## 1. Building a function for first time

```vetra
# Standard function
$fn: $name <- "{Function_Name}"(*args, **kwargs){
   # function body and function code
   $ret value; # or
   $ret [*values] or
   $ret (*values) or
   $ret {*values};
   # A generator/iterator function uses `$yld value;` instead (see "Return and yield keywords" below).
}

# Micro/nano level routine function
$fn: $routine:$name <- "{Routine_Name}"(*args, **kwargs){
   # low-latency routine execution
   $ret value;
}

# Asynchronous function
$async $fn: $name <- "{Async_Function_Name}"(*args, **kwargs){
   res = await some_task();
   ack res;
   $ret res;
}
```

### Return and yield keywords (normative)

| Keyword | Meaning | Notes |
| :--- | :--- | :--- |
| **`$ret`** | Canonical return: leaves the current `$fn` / `$mtd` / routine and gives its value(s) to the caller (`$ret v;`, `$ret [a, b];`, `$ret (a, b);`, `$ret {a, b};`, or bare `$ret;` for `$void`). | The only return keyword. The older spellings `ret` and `$return:` are not defined (`E0811`). |
| **`$yld`** | Canonical generator yield (Python `yield` semantics): suspends a generator/iterator `$fn`, produces one value to the consumer, and is resumable at the next pull. A `$fn` that contains `$yld` is a generator; `$ret;` inside it ends the sequence. | Bare `yld` and Python-style `yield` are not keywords: they are ordinary identifiers, and using them as a statement is `E0811`. |
| **`$yield`** | Cooperative **scheduler** yield: returns the current `$routine` / `$micro_routine` to the runqueue. Produces no value. | Different from `$yld`. See [`operations.md`](operations.md). |

```vetra
$fn:"evens"(u32 limit) -> $iter[u32] {
    $var: u32 i <- 0;
    while (i < limit) {
        $yld i;                  # produce a value, suspend, resume here on next pull
        i += 2;
    }
    $ret;                        # end of sequence
}

$routine:"worker"() {
    $yield;                      # give the CPU back to the scheduler (no value)
    $ret;
}
```

### Docstrings on functions
A triple-quoted literal that is the first statement of the function body is its docstring (`$doc`); see [`constants,notations-and-operators.md`](constants,notations-and-operators.md) Section 9.2. The same rule applies to `$mtd`, `$cls`, `$struct`, `$trait`, `$enum`, `$stmac` and modules.

## 2. Modifying a function

### a. bare modification directly

```vetra
@fn: $name <- "{Function_Name}"
{
    @args: (*args, **kwargs)  # write the modified arguments here
    @body: {
        # updated or modified body here also can use original function output here to extend the function by calling `$fslf` which is returns original function's values on which you may work on.
        # it works like this: "value = $fslf; or out = $fslf[0:1];... so on" note that this only works at beginning of the body so they needs to be stored inside a var inside a function body.
        # same kind of `$ret` or `$yld` statements here as well.
    }
}
```

### b. with overload

```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@fn: $name <- "{Function_Name}"
{
    @args: (*args, **kwargs)
    @body: {
        # updated logic for version 0.0.1
        $ret value;
    }
}
```

### c. with namespace

```vetra
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@fn: $name <- "{Function_Name}"
{
    @args: (*args, **kwargs)
    @body: {
        $ret value;
    }
}
```

## 3. Calling a Function

```vetra
# Standard call
out = $fn:"{Function_Name}"(*args, **kwargs) # when there are multiple modules with same name or
out = "{Function_Name}"(*args, **kwargs)

# Calling an overloaded version
out = "{Function_Name}."0.0.1"(*args, **kwargs)

# Calling with references
out = func(&(*args, **kwargs))
```

# CLASSES

- **NOTE**: use `$` only when building class for first time and `@` for modifying that class.
- **NOTE**: we call `method` (or `mtd`) here instead of `function`, and `attr` here instead of `variable`.
- **NOTE**: **A class can be composed by a collection of structs + functions**. Structs provide structured data records, memory layouts, and state representations, while functions provide algorithms, routines, and behavioral execution logic.

## 1. Building a class for first time

- **NOTE**: All the methods and attributes defined by names starting with `_` will be ignored by `$all` and needs to explicitly added if required and the ones starting with `$_` will be completely ignored and is completely forbidden to be inherited and will throw an error if trying to include it as well.
- **NOTE**: All the methods and attributes defined by names ending with `_` will be ignored while trying to copy an already instantiated class object and needs to be passed explicitly if required and the ones ending with `_$` will be completely ignored and is completely forbidden to be used by class object and also in copy of instantiated class object as they are internal class methods and attributes and will throw an error if trying to call as well.
- **NOTE**: Because non-inheritable members start with **`$_`** and internal non-object-callable members end with **`_$`**, combining both yields **`$_name_$`** rather than `__name__`—completely avoiding accidental dunder methods or attributes in classes; Phase-0 engine-only `__xxx__` dunder variables remain strictly forbidden inside classes (`E0802`) and functions (`E0801`) with zero exceptions, as defined in [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md).

```vetra
# a. Standalone or Parent class definition:
$cls:$name <- "{Class_Name}"{
    # statement to control inheritance depth if this class is a parent class:
    if $pcls{
        $idep:set <- 2;
        $iht:$mtd{;}; # to define all methods or
        $iht:$mtd::$all; # or write inside curly braces methods to be inherited no need to write $init as it will be explicitly inherited and same goes for attribute as:

        $iht:$attr{;}; # or
        $iht:$attr::$all; # or you may include both as:

        $iht::$all; # to include every method and attributes or
        $iht{;}; # or inside these curly braces.
        # only these will be inherited and if you do not define this then it is understood that inheritance to everything to infinite.
    };

    # Class initialization stage (strictly for instance initialization and attributes)
    $mtd: $init(*args, **kwargs){
        $cslf.attr1 <- args[0];
        $cslf.attr2 <- kwargs["key"];
    }

    # Dynamic attribute definition stage (to define/modify/add/delete attributes)
    $mtd: $attr(*args, **kwargs){
        # runtime attribute manipulation
    }

    # Static method (does not depend on class instance, can be called directly)
    $static $mtd: $name <- "helper"(*args){
        $ret args[0] * 2;
    }

    # Instance method
    $mtd:$name <- "{Method_Name}"(*args, **kwargs){
        # method body accessing attributes via $cslf
        $ret $cslf.attr1;
    }
}

# b. Child class inheriting from a parent class:
$cls: ($name <- "{Child_Class_Name}"; $parent <- "{Parent_Class_Name}"){
    # or: $cls:$name <- "{Child_Class_Name}" inherits "{Parent_Class_Name}"{
    if $chcls{
        $iht:$mtd{;}; # to define all methods or
        $iht:$mtd::$all; # or write inside curly braces methods to be inherited no need to write $init as it will be explicitly inherited and same goes for attribute as:

        $iht:$attr{;}; # or
        $iht:$attr::$all; # or you may include both as:

        $iht::$all; # to include every method and attributes or
        $iht{;}; # or inside these curly braces.
    };

    $mtd:$init(*args, **kwargs){
        # call parent initializer:
        $super.$init(*args, **kwargs); # or $pcls.$mtd:$init(*args, **kwargs);

        # initialize child attributes:
        $cslf.child_attr <- "value";
    }

    $mtd:$name <- "{Child_Method_Name}"(*args, **kwargs){
        # call parent method:
        parent_res = $super.$mtd:"{Parent_Method}"();
        $ret parent_res;
    }
}

# c. Class composed by collection of structs + functions:

# Defining data structs for memory layout and payload
$struct: $name <- "HeaderInfo"{
    int32 packet_id;
    str protocol;
}

$struct: $name <- "PayloadData"{
    Arr[int8:1024] buffer;
    int32 length;
}

# Standalone functions providing computational logic
$fn: $name <- "calculate_checksum"(data){
    # checksum calculation routine
    $ret 0xABCD;
}

# Composing the class from collection of structs + functions
$cls: $name <- "NetworkPacket"{
    # Composed structs: providing data layout and state records
    $struct: HeaderInfo header;
    $struct: PayloadData payload;

    $mtd: $init(id, proto, buf_data){
        $cslf.header <- $struct:HeaderInfo(packet_id <- id, protocol <- proto);
        $cslf.payload <- $struct:PayloadData(buffer <- buf_data, length <- 1024);
    }

    # Composed functions: methods invoking standalone functions or embedding function logic
    $mtd: $name <- "verify"(){
        checksum = calculate_checksum($cslf.payload.buffer);
        $ret checksum == 0xABCD;
    }

    $mtd: $name <- "get_header"(){
        $ret $cslf.header;
    }
}
```

## 2. Updating the class

### a. simple update

- **NOTE**: Use `$` for new methods and attributes, and `@` for updating/modifying existing ones.

```vetra
@cls:$name <- "{Class_Name}"(*args, **kwargs){
    $attr: {*args, **kwargs} # define all args needed old + new ones.

    # adding a new method using $
    $mtd:$name <- "{New_Method}"(*($attr), *argsv, **kwargsv){
        # new method body
    }

    # modifying an existing method using @
    @mtd: "{Existing_Method}"(*args, **kwargs){
        # updated method body
    }

    $cslf.$init.reload($mtd::"{New_Method}") # <- now this reinitialize the updated `$init` function.
}
```

### b. with overload

```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@cls:$name <- "{Class_Name}"(*args, **kwargs){
    $mtd:$name <- "{New_Method}"(*args, **kwargs){
        # new method body for v0.0.1
    }
}
```

### c. with namespace

```vetra
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@cls:$name <- "{Class_Name}"(*args, **kwargs){
    $mtd:$name <- "{New_Method}"(*args, **kwargs){
        # new method body for v0.0.1 in namespace
    }
}
```

## 3. Instantiating

### a. the class object

```vetra
# Standard instantiation
$obj:new::"{object_name}" <- $cls:$name::"{Class_Name}"(*args, **kwargs)   # or
new_obj = "{Class_Name}"(*args, **kwargs)                                 # or
new_obj = $cls:{Class_Name}(*args, **kwargs)

# Calling an overloaded version
new_obj_v1 = "{Class_Name}."0.0.1"(*args, **kwargs)
```

### b. copying or assigning the class

```vetra
$obj:new::"{object_name}" <- $cls:$name::"{Class_Name}"   # or
new_obj = "{Class_Name}"
```

### c. Accessing and modifying attributes on an instance object

```vetra
# reading an attribute
val = new_obj.attr1;   # or
val = $obj:new::"{object_name}".attr1;

# modifying an attribute
new_obj.attr1 <- new_val;   # or
new_obj.attr1 = new_val;

# inspecting instance attributes
all_attrs = new_obj.$attrs;
```

### d. Calling methods on an instance object

```vetra
# direct method invocation
res = new_obj.method_name(*args, **kwargs);   # or

# explicit method invocation via dispatch
res = new_obj.$mtd:"{Method_Name}"(*args, **kwargs);

# static method invocation directly on class
res = "{Class_Name}".helper(10);
```

# ENUMS

- **NOTE**: use `$` only when building enum for first time and `@` for modifying that enum.

## 1. Building an enum for first time

```vetra
$enum:$name <- "{Enum_Name}"{
    MEMBER_1 <- 0;
    MEMBER_2 <- 1;
    MEMBER_3 <- 2;
    # or auto-incremented / default values:
    MEMBER_A;
    MEMBER_B;
    MEMBER_C;
}
```

- **NOTE**: Enums can also be explicitly typed (e.g. `str`, `int32`):

```vetra
$enum: ($name <- "{Enum_Name}"; $dtype: str){
    STATUS_OK <- "OK";
    STATUS_WARN <- "WARN";
    STATUS_ERR <- "ERROR";
}
```

## 2. Modifying an enum

### a. Adding

```vetra
@enum:"{Enum_Name}".add{
    MEMBER_4 <- 3;
    MEMBER_D;
}
```

### b. Deletion

```vetra
@enum:"{Enum_Name}".rm{
    MEMBER_2;
    MEMBER_B;
}
```

### c. with overload

```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@enum: "{Enum_Name}"{
    MEMBER_1 <- 10;
    MEMBER_2 <- 20;
}
```

### d. with namespace

```vetra
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@enum: "{Enum_Name}"{
    MEMBER_1 <- 10;
    MEMBER_2 <- 20;
}
```

## 3. Accessing and using an enum

```vetra
# member value access
val = "{Enum_Name}"::MEMBER_1;   # or
val = $enum:"{Enum_Name}"::MEMBER_1;

# checking member existence
exists = "{Enum_Name}".has("MEMBER_1");

# getting all members or values
all_members = "{Enum_Name}".$all;
all_names = "{Enum_Name}".$keys;
all_values = "{Enum_Name}".$values;
```

# CONSTANTS

- **NOTE**: use `$` only when defining a constant for first time and `@` for modifying that constant.
- **NOTE**: constants are immutable once assigned and cannot be reassigned with regular assignment (`=`, `<-`). Modification requires `@const`.

## 1. Defining a constant for first time

```vetra
# untyped or inferred constant
$const: $name <- "{Const_Name}" <- {Value};   # or

# explicitly typed constant
$const: int32:MAX_CONNECTIONS <- 1024;
$const: float32:PI <- 3.14159;
$const: str:DEFAULT_HOST <- "localhost";
$const: cmplx32:UNIT_PHASOR <- c'0+1j';
```

## 2. In-Place Immutability Conversion

- Existing mutable variables can be converted into constants in-place:

```vetra
float pie = pi;
$const: pie;   # forcefully converts the variable to an immutable version
```

## 3. Modifying a constant

### a. Simple modification

```vetra
@const: "{Const_Name}" <- {New_Value};   # or
@const: int32:MAX_CONNECTIONS <- 2048;
```

### b. with overload

```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@const: "{Const_Name}" <- {New_Value};
```

### c. with namespace

```vetra
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@const: "{Const_Name}" <- {New_Value};
```

## 4. Accessing a constant

```vetra
# direct access
val = "{Const_Name}";   # or
val = $const:"{Const_Name}";

# cross-namespace access
val = "{Namespace_Name}"::"{Const_Name}";   # or
val = $const:"{Namespace_Name}::{Const_Name}";
```

# VARIABLES

- **NOTE**: use `$` only when defining a variable for first time and `@` for modifying that variable's properties.
- **NOTE**: `$var` represents mutable variables. Constants are a strict subset of variables.

## 1. Defining a variable for first time

### a. Standard variable declarations

```vetra
# Untyped / type-inferred variables
$var: $name <- "counter" <- 0;
$var: $name <- "label" <- "node-01";

# Explicitly typed variables (scalar data types from int4 to int8k, uint4 to uint16k, float4 to float16k, char, str, complex)
int32 count = 0;
float64 rate <- 0.05;
str node_id <- "worker-1";
cmplx-float32 impedance <- c'10.5+2.1j';

# Group and directional assignments
a <- 10;               # Left single assignment
10 -> a;               # Right single assignment
(a, b, c) <-- (1, 2, 3);    # Left group assignment
(1, 2, 3) --> (a, b, c);    # Right group assignment
((a, b), (c, d)) <--- ((1, 2), (3, 4)); # Left collection of groups assignment
```

### b. Memory and Pointer Variables

```vetra
# Address-of and pointer dereference
int32 x <- 100;
&x;                    # Memory address location of x
*ptr;                  # Pointer dereference of ptr

# Pointer relationship operators
ptr1 <-=> var1;        # ptr1 is pointer to var1
var1 <=-> ptr1;        # var1 is pointed to by ptr1
ptr1 <==> ptr2;        # mutual pointers pointing to each other
ref1 <&-> var1;        # ref1 address reference to var1
var1 <-&> ref1;        # var1 address reference to ref1

# Dynamic memory allocation
ptr = alloc(int32, 1024);     # dynamic memory allocation
vptr = valloc(4096);          # page-aligned virtual memory
dealloc(ptr);                 # free allocated memory
tny-ptr tptr = &x;            # memory-efficient constrained tiny pointer
```

## 2. Modifying a variable

```vetra
# In-place value modification
count <- count + 1;
rate <- 0.10;

# Changing variable attributes / data type
@var: "counter".chg{
    $dtype: set(int64);
}

# Converting to immutable constant in-place
$const: counter;
```

## 3. Accessing a variable

```vetra
val = counter;
val = "{Namespace_Name}"::counter; # cross-namespace access
```

# LISTS

- **NOTE**: use `$` only when building list for first time and `@` for modifying that list.

## 1. Building a list for first time

```vetra
# Untyped dynamic list
$list: $name <- "items" <- [1, 2, 3, "four", 5.0];

# Typed list
$list: ($name <- "numbers"; $dtype: int32) <- [10, 20, 30, 40];

# Empty list definition
$list: $name <- "buffer_queue" <- [];
```

## 2. Modifying a list

```vetra
# Element insertion and removal
@list: "items".add(100);       # append element
@list: "items".insert(0, -1);  # insert at index
@list: "items".rm(2);          # remove by value or index

# Overload version
$overload <- "0.0.1"
@list: "items" <- [100, 200, 300];
```

## 3. Accessing and using a list

```vetra
# Indexing and slicing
first = items[0];
sub = items[1:3];

# List inspection
len = items.$len;
all_items = items.$all;
```

# TUPLES

- **NOTE**: tuples are immutable ordered collections once created. Use `$` to define for first time.

## 1. Building a tuple for first time

```vetra
# Standard tuple
$tuple: $name <- "coords" <- (10, 20, 30);
$tuple: $name <- "record" <- ("id-01", 127.0.0.1, 8080);
```

## 2. Accessing and Destructuring

```vetra
# Direct indexing
x = coords[0];
y = coords[1];

# Tuple destructuring / unpacking
(*vals) = coords;              # unpack all into variables
(first, *rest) = record;       # head and tail destructuring
```

# DICTIONARIES

- **NOTE**: use `$` only when building dictionary for first time and `@` for modifying that dictionary.

## 1. Building a dictionary for first time

```vetra
$dict: $name <- "config" <- {
    "host": "127.0.0.1",
    "port": 9000,
    "ssl": true
};

# Typed dictionary
$dict: ($name <- "lookup"; $key_type: str; $val_type: int32) <- {
    "alpha": 1,
    "beta": 2
};
```

## 2. Modifying a dictionary

```vetra
# Adding or updating keys
@dict: "config".add{"timeout": 30};
@dict: "config".chg{"port": 9001};
@dict: "config".rm{"ssl"};

# In-place dynamic assignment
config["retries"] <- 3;
```

## 3. Accessing and using a dictionary

```vetra
val = config["host"];
keys = config.$keys;
values = config.$values;
all_pairs = config.$all;
```

# SETS

- **NOTE**: sets are unordered collections of unique elements.

## 1. Building a set for first time

```vetra
$set: $name <- "tags" <- {"admin", "operator", "viewer"};
$set: ($name <- "ids"; $dtype: int32) <- {101, 102, 103};
```

## 2. Modifying a set

```vetra
@set: "tags".add("auditor");
@set: "tags".rm("viewer");
```

## 3. Set Operations

```vetra
# Set algebra operators
s_union = set_a | set_b;        # Union
s_inter = set_a & set_b;        # Intersection
s_diff = set_a - set_b;         # Difference
s_symm = set_a ^ set_b;         # Symmetric difference
is_in = tags.has("admin");      # Element membership
```

# ARRAYS

- **NOTE**: arrays are fixed-size or multi-dimensional contiguous memory collections.

## 1. Building an array for first time

```vetra
# Canonical syntax: Arr[dtype:size]
$arr: $name <- "matrix_1d" <- Arr[int32:1024];
$arr: $name <- "matrix_2d" <- Arr[float64:16, 16];

# Initialized array
$arr: $name <- "weights" <- Arr[float32:4] <- [0.1, 0.2, 0.3, 0.4];
```

## 2. Modifying an array

```vetra
@arr: "weights".chg{
    [0] <- 0.99;
}
```

## 3. Accessing an array

```vetra
val = weights[0];
row_val = matrix_2d[2, 3];
slice_val = matrix_1d[0:64];
```

# BUFFERS

- **NOTE**: use `$` only when building buffer for first time and `@` for modifying that buffer.
- **NOTE**: Supported buffer architectures: `SISO`, `SIPO`, `PIPO`, `PISO`, `LILO`, `LIFO`, `FIFO`, `FILO`, `Universal`.

## 1. Building a buffer for first time

```vetra
# Canonical syntax: BUF[type:size]
$buf: $name <- "rx_stream" <- BUF[FIFO:1024];
$buf: $name <- "tx_stack" <- BUF[LIFO:512];
$buf: $name <- "serial_io" <- BUF[SIPO:64];
$buf: $name <- "univ_buf" <- BUF[Universal:2048];
```

## 2. Modifying a buffer

```vetra
@buf: "rx_stream".chg{
    $size: 2048;
}
```

## 3. Buffer Shift, Rotate, and Clock Operations

```vetra
# Buffer shift operators
rx_stream <&s 1;        # bitwise left shift
rx_stream <<&s 2;       # value left shift inside buffer
rx_stream >&s 1;        # bitwise right shift
rx_stream >>&s 2;       # value right shift inside buffer

# Buffer rotate operators
rx_stream <&r 1;        # bitwise left rotate
rx_stream <<&r 1;       # value left rotate inside buffer
rx_stream >&r 1;        # bitwise right rotate
rx_stream >>&r 1;       # value right rotate inside buffer

# Synchronization
clock rx_stream;        # synchronous clock edge trigger
trigger rx_stream;      # sync/async operational trigger
```

# REGISTERS

- **NOTE**: hardware/virtual registers for bit-level computation, state flags, and accumulator logic.

## 1. Building a register for first time

```vetra
$reg: ($name <- "ACC"; $bits <- 64; $mode <- Universal);
$reg: ($name <- "STATUS_REG"; $bits <- 16);
```

## 2. Modifying a register

```vetra
@reg: "ACC".chg{
    $bits: 128;
}
```

## 3. Register Micro-instructions

```vetra
# Register shift/rotate micro-instructions
ACC.LS(2);              # Left shift
ACC.RS(2);              # Right shift
ACC.LR(1);              # Left rotate
ACC.RR(1);              # Right rotate

# Setting and reading bits
ACC <- 0xDEADBEEF;
flag = STATUS_REG[0];   # read bit 0
```

# QUEUES

- **NOTE**: sequential First-In-First-Out data structures.

## 1. Building a queue for first time

```vetra
$queue: $name <- "task_queue" <- {};
$queue: ($name <- "event_queue"; $dtype: str; $capacity <- 500);
```

## 2. Modifying a queue

```vetra
@queue: "task_queue".chg{
    $capacity <- 1000;
}
```

## 3. Using a queue

```vetra
# Enqueue, Dequeue, Peek
task_queue.enqueue(task_item);
item = task_queue.dequeue();
next_item = task_queue.peek();
count = task_queue.count();
is_empty = task_queue.is_empty();
```

# HASH TABLES

- **NOTE**: high-speed memory lookup key-value mapping containers.

## 1. Building a hash table for first time

```vetra
$ht: $name <- "symbol_table"{
    $buckets <- 256;
    $probe <- linear;   # or quadratic, chain
}
```

## 2. Modifying a hash table

```vetra
@ht: "symbol_table".add{
    "symbol_x": 0x1000;
}
@ht: "symbol_table".rm{
    "symbol_old";
}
```

## 3. Accessing a hash table

```vetra
addr = symbol_table["symbol_x"];
has_key = symbol_table.has("symbol_x");
```

# LINKED LISTS

- **NOTE**: dynamically allocated pointer-connected sequence nodes.

## 1. Building a linked list for first time

```vetra
# Singly or doubly linked list
$ll: ($name <- "packet_chain"; $type <- doubly_linked){
    $node_type: str;
}
```

## 2. Modifying a linked list

```vetra
@ll: "packet_chain".add("node_data");
@ll: "packet_chain".insert(0, "head_data");
@ll: "packet_chain".rm("head_data");
```

## 3. Accessing and traversing

```vetra
head_node = packet_chain.$head;
next_node = head_node.*next;
prev_node = next_node.*prev;
```

# TREES

- **NOTE**: conditional and non-conditional binary or multi-branch tree structure containers.

## 1. Building a tree for first time

```vetra
# Binary or multi-branch tree
$tree: ($name <- "ast_tree"; $type <- binary){
    $root: "root_expr";
}

# Conditional decision tree
$tree: ($name <- "decision_tree"; $type <- conditional){
    $branches: 4;
}
```

## 2. Modifying a tree

```vetra
@tree: "ast_tree".insert("child_node", parent <- "root_expr");
@tree: "ast_tree".rm("child_node");
```

## 3. Traversing a tree

```vetra
ast_tree.traverse(inorder);
ast_tree.traverse(preorder);
ast_tree.traverse(postorder);
```

# STATE MACHINES

- **NOTE**: use `$` only when building state machine for first time and `@` for modifying.
- **NOTE**: In all state machines, **every individual state MUST strictly be defined as a `$struct`**. Classes are not permitted as states; states are structured records containing state parameters, registers, outputs, and flags.
- **NOTE**: Supported state machine models:
  1. `finite-state-machines` (FSM)
  2. `finite-state-automaton` (FSA)
  3. `mealy-machine` (output determined by current state struct and current input)
  4. `moore-machine` (output determined solely by current state struct)
  5. `markov-chain` (stochastic transition probabilities across state structs)
  6. `regular-expressions`
  7. `non-finite continuous linear state systems` (continuous state vector in struct)
  8. `non-finite continuous non-linear state systems`
  9. `continuously approximated non finite state systems`
  10. `local space-time approximated non finite state systems`
  11. `non-linear chaotic state systems`

## 1. Building a state machine for first time

### a. Standard Discrete State Machine (Every state as a $struct)

```vetra
# Every state is defined as an individual $struct
$struct: $name <- "IdleState"{
    int32 state_id <- 0;
    str status <- "IDLE";
    bool ready <- true;
}

$struct: $name <- "ActiveState"{
    int32 state_id <- 1;
    str status <- "RUNNING";
    float32 power_level <- 0.85;
}

$struct: $name <- "FaultState"{
    int32 state_id <- 9;
    str status <- "ERROR";
    int32 error_code <- 0x404;
}

# State machine binding state structs
$stmac: ($name <- "motor_controller"; $model <- mealy_machine){
    # All states registered as structs
    $states: [$struct:IdleState, $struct:ActiveState, $struct:FaultState];
    $init: $struct:IdleState;

    # Transitions triggered by clock/trigger and conditions
    $transition: (from: IdleState, to: ActiveState, on: trigger, if: speed > 0);
    $transition: (from: ActiveState, to: FaultState, on: trigger, if: temp > 100);
    $transition: (from: FaultState, to: IdleState, on: reset);
}
```

### b. Moore and Markov State Machines (State Structs with Outputs & Probabilities)

```vetra
# Moore Machine: Output vector stored directly inside the state struct
$struct: $name <- "MooreStateA"{
    int32 id <- 0;
    int32 out_code <- 0b001;    # output strictly determined by state struct
}

$struct: $name <- "MooreStateB"{
    int32 id <- 1;
    int32 out_code <- 0b010;
}

$stmac: ($name <- "traffic_light"; $model <- moore_machine){
    $states: [$struct:MooreStateA, $struct:MooreStateB];
    $init: $struct:MooreStateA;
    $transition: (from: MooreStateA, to: MooreStateB, on: clock);
}

# Markov Chain: State struct holds state payload and emission probabilities
$struct: $name <- "WeatherSunny"{
    int32 id <- 0;
    float32 prob_stay <- 0.70;
    float32 prob_rain <- 0.30;
}

$struct: $name <- "WeatherRainy"{
    int32 id <- 1;
    float32 prob_stay <- 0.50;
    float32 prob_sunny <- 0.50;
}

$stmac: ($name <- "weather_markov"; $model <- markov_chain){
    $states: [$struct:WeatherSunny, $struct:WeatherRainy];
    $init: $struct:WeatherSunny;
    $transition: (from: WeatherSunny, to: WeatherRainy, on: clock, prob: WeatherSunny.prob_rain);
    $transition: (from: WeatherRainy, to: WeatherSunny, on: clock, prob: WeatherRainy.prob_sunny);
}
```

### c. Continuous and Non-Linear State Systems (State Vectors in Structs)

```vetra
# Continuous State Vector Struct
$struct: $name <- "LinearVectorState"{
    Arr[float64:4] x;           # state coordinate vector in struct
    Arr[float64:4] dx;          # state differential velocity vector in struct
    float64 time_delta <- 0.001;
}

$stmac: ($name <- "kalman_state_system"; $model <- continuous_linear){
    $states: [$struct:LinearVectorState];
    $init: $struct:LinearVectorState;
    $transition: (from: LinearVectorState, to: LinearVectorState, on: clock, eval: dx * time_delta);
}
```

## 2. Modifying a state machine

### a. Adding a new state struct and transition

```vetra
# Define new state struct
$struct: $name <- "StandbyState"{
    int32 state_id <- 2;
    str status <- "STANDBY";
    float32 power_level <- 0.10;
}

# Add state struct to state machine
@stmac: "motor_controller".add{
    $state: $struct:StandbyState;
    $transition: (from: IdleState, to: StandbyState, on: clock);
    $transition: (from: StandbyState, to: ActiveState, on: trigger);
}
```

### b. Removing a state struct or transition

```vetra
@stmac: "motor_controller".rm{
    $state: $struct:StandbyState;
}
```

### c. with overload

```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@stmac: "motor_controller"{
    $init: $struct:StandbyState;
}
```

### d. with namespace

```vetra
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@stmac: "motor_controller"{
    $init: $struct:StandbyState;
}
```

## 3. Executing and Controlling a State Machine

```vetra
# State machine lifecycle controls
start motor_controller;
pause motor_controller;
restart motor_controller;
hlt motor_controller;

# Triggering state advancement
clock motor_controller;        # advance synchronous state
trigger motor_controller;      # advance on sync/async trigger

# Reading active state (returns the active state $struct)
active_struct = motor_controller.$state;
curr_id = motor_controller.$state.state_id;
curr_status = motor_controller.$state.status;
```

# PIPELINES

- **NOTE**: use `$` only when building pipeline for first time and `@` for modifying.
- **NOTE**: Pipelines can scale from low-level **CPU and Memory Management** routines up to **highly complex, heterogeneous multi-system pipelines** composing hardware resources, buffers, registers, state machines, signal processing, and asynchronous tasks.
- **NOTE**: Supported instruction and threading models:
  - `SISE`: Single Instruction Single Execution
  - `SIME`: Single Instruction Multiple Execution
  - `MISE`: Multiple Instruction Single Execution
  - `MIME`: Multiple Instruction Multiple Execution
- **NOTE**: Hardware resource binding: pipelines can explicitly allocate and control `$pu` (CPU/GPU/vCPU/vGPU), `$mem`, and `$store`.

## 1. Building a pipeline for first time

### a. Low-Level Memory and CPU Management Pipeline

- Pipelines can directly orchestrate memory allocation, page mapping, defragmentation, and CPU thread pools:

```vetra
# Dedicated pipeline managing physical/virtual memory and CPU lifecycle
$pl: ($name <- "mem_cpu_manager"; $threading <- SISE){
    # Target resource constraints
    $pu: {$type: "cpu"; $cores: 4; $threads: 8;};
    $mem: {$size: "2 GB";};

    # Stage 1: Virtual memory page allocation and MMU table entry mapping
    $stage: 1 <- $routine:"allocate_pages"(){
        vptr = valloc(65536);          # allocate page-aligned virtual memory
        vpage_entry = vpage(vptr);      # map virtual page table entry
        $ret vptr;
    };

    # Stage 2: Memory zeroing and initialization
    $stage: 2 <- $fn:"zero_memory"(vptr){
        calloc(vptr, 65536);
        $ret vptr;
    };

    # Stage 3: Memory defragmentation and garbage collection maintenance
    $stage: 3 <- $routine:"maintenance"(){
        dfrag;                          # trigger memory defragmentation engine
        gc;                             # trigger garbage collector
    };

    # Stage 4: Clean memory deallocation and page release
    $stage: 4 <- $fn:"release"(vptr){
        vdealloc(vptr);                 # free virtual memory back to the system
    };
}
```

### b. High-Throughput Buffered Stream Pipeline

- Pipelines integrating hardware FIFO/LIFO/SIPO buffers and vectorized parallel execution:

```vetra
$pl: ($name <- "buffered_stream_pipeline"; $threading <- SIME){
    $pu: {$type: "cpu"; $cores: 8; $threads: 16;};
    $buf: $name <- "ingress_buf" <- BUF[FIFO:4096];

    # Stage 1: Ingesting streaming data into hardware buffer
    $stage: 1 <- $fn:"ingest"(raw_bytes){
        ingress_buf.enqueue(raw_bytes);
        trigger ingress_buf;
        $ret ingress_buf;
    };

    # Stage 2: Parallel value shift and SIME computation
    $stage: 2 <- $fn:"vector_transform"(buf){
        # value right shift across buffer elements
        $ret buf >>&s 1;
    };

    # Stage 3: Accumulator register write
    $stage: 3 <- $routine:"store_acc"(val){
        ACC <- val;
        clock ACC;
    };
}
```

### c. Highly Complex Heterogeneous Hybrid Pipeline

- Full-scale pipeline composing hardware resources, interrupts, structs, state machines, signal processing, and asynchronous network storage:

```vetra
$pl: ($name <- "telemetry_hybrid_pipeline"; $threading <- MIME){
    # Heterogeneous hardware resource configuration
    $pu: {$type: "gpu"; $cores: 2048; $threads: 4096; $handles: 4;};
    $mem: {$type: "gpu"; $size: "16 GB";};
    $store: {$type: "nvme"; $size: "1 TB";};

    # Stage 1: Peripheral hardware activation and interrupt synchronization
    $stage: 1 <- $routine:"hardware_init"(){
        en peripheral_sensor;           # enable sensor peripheral
        intr(0x21);                     # trigger software interrupt ISR
        $ret read_sensor_packet();
    };

    # Stage 2: Data packet validation using structured state
    $stage: 2 <- $fn:"validate_packet"(packet){
        if (packet.crc !== 0x00){
            $ret packet;
        } else {
            jmp fault_handler;
        }
    };

    # Stage 3: State machine integration (where every state is a struct)
    $stage: 3 <- $stmac:"motor_controller";

    # Stage 4: Spectral signal transformation (FFT pipeline integration)
    $stage: 4 <- $sig:"audio_fft_pipeline";

    # Stage 5: Asynchronous multi-system dispatch with counter synchronization
    $stage: 5 <- $async $fn:"sync_and_store"(data){
        counter.trigger;                # synchronize multi-system counter
        await storage_node.save(data);   # await async I/O
        ack data;                       # acknowledge completion
        $ret data;
    };
}
```

### d. High-Scale Pipeline with Traffic Controller & Multi-Handle MIME Orchestration

- Complex pipelines can be orchestrated and load-balanced via a dedicated `$traffic_controller`:

```vetra
# Traffic controller instance for pipeline cluster
$traffic_controller: $name <- "pipeline_tc"{
    $policy: priority_qos;
    $queues: {
        $p0: $queue: ($name <- "fast_path"; $capacity <- 2048);
        $p1: $queue: ($name <- "bulk_path"; $capacity <- 32768);
    };
    $backpressure: {
        $high_watermark: 0.80;
        $action: throttle;
    };
}

# Massively parallel pipeline bound to traffic controller
$pl: ($name <- "mesh_data_pipeline"; $threading <- MIME){
    $pu: {
        $type: "gpu";
        $cores: 4096;
        $threads: 8192;
        $handles: ["h_rx", "h_dsp", "h_tx"];
    };
    $tc: "pipeline_tc";

    # Stage 1: Ingestion routed by traffic controller
    $stage: 1 <- $routine:"tc_ingest"(stream){
        pipeline_tc.route(stream, priority <- p0);
        $ret stream;
    };

    # Stage 2: Parallel execution across handles
    $stage: 2 <- $fn:"parallel_compute"(stream){
        scatter(stream, handles: ["h_rx", "h_dsp"], chunk_size: 8192);
        gather(handles: ["h_rx", "h_dsp"], target: processed_buf);
        $ret processed_buf;
    };

    # Stage 3: Direct dispatch to egress handle
    $stage: 3 <- $async $fn:"egress"(buf){
        pipeline_tc.dispatch(buf, target_handle <- "h_tx");
        ack buf;
    };
}
```

### e. Cache-Optimized Pipeline with Prefetch Streams & Streaming Stores

- Real-time or bulk high-throughput pipelines can integrate explicit `$cache` topology configurations, hardware prefetch streams, cache line writebacks (`clwb`), and non-temporal streaming stores (`stream_store`) to achieve zero-pollution memory operations:

```vetra
# Cache-optimized pipeline bypassing intermediate cache hierarchies
$pl: ($name <- "cache_aware_etl_pipeline"; $threading <- SIME){
    $pu: {$type: "cpu"; $cores: 16; $threads: 32;};
    $cache: {
        $topology: "cpu_cache_mesh";
        $line_size: 64;
        $l1d_prefetch: true;
    };

    # Stage 1: Software prefetching stream chunks ahead of processing
    $stage: 1 <- $routine:"prefetch_stage"(stream_chunk){
        # Prefetch next chunk with read intent and temporal locality
        prefetch_stream(&stream_chunk, $distance <- 1024, $channels <- 2);
        $ret stream_chunk;
    };

    # Stage 2: In-cache transformation utilizing L1/L2 fast cache
    $stage: 2 <- $fn:"transform_stage"(chunk){
        processed = chunk |> vectorized_transform;
        # Write back dirty lines without evicting to retain warm cache
        clwb(&processed);
        $ret processed;
    };

    # Stage 3: Non-temporal streaming store directly to main memory bypassing L1/L2
    $stage: 3 <- $routine:"streaming_egress"(processed_data){
        stream_store(&egress_buffer, processed_data);
        sfence;                      # drain write-combining buffer to memory
        $ret egress_buffer;
    };
}
```

## 2. Modifying a pipeline

### a. Adding a stage

```vetra
@pl: "telemetry_hybrid_pipeline".add{
    $stage: 6 <- $fn:"broadcast_metrics";
}
```

### b. Changing pipeline resource or threading model

```vetra
@pl: "telemetry_hybrid_pipeline".chg{
    $threading <- MIME;
    $pu: {$type: "gpu"; $cores: 4096;};
}
```

### c. Removing a stage

```vetra
@pl: "telemetry_hybrid_pipeline".rm{
    $stage: 6;
}
```

### d. with overload

```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@pl: "telemetry_hybrid_pipeline"{
    $stage: 1 <- $routine:"fast_hw_init";
}
```

### e. with namespace

```vetra
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@pl: "telemetry_hybrid_pipeline"{
    $stage: 1 <- $routine:"fast_hw_init";
}
```

## 3. Executing and Controlling Pipelines

```vetra
# 1. Piped sequential execution via |> operator
output = raw_input |> mem_cpu_manager;
final_result = raw_bytes |> stage_1 |> stage_2 |> stage_3;

# 2. Asynchronous execution with await and acknowledgement
$async out = telemetry_hybrid_pipeline.run(raw_input);
await out;
ack out;

# 3. Pipeline lifecycle controls
start telemetry_hybrid_pipeline;
pause telemetry_hybrid_pipeline;
restart telemetry_hybrid_pipeline;
hlt telemetry_hybrid_pipeline;
```

# CONDITIONAL LOGIC CONTAINERS

- **NOTE**: containers encapsulating branching rules and pattern-matching tables.

## 1. Building a conditional logic container for first time

```vetra
$cl: $name <- "dispatch_rules"{
    switch (status_code){
        case 200: $ret "OK";
        case 404: $ret "NOT_FOUND";
        case 500: $ret "SERVER_ERROR";
        else: $ret "UNKNOWN";
    }

    # Comparison evaluations: ==, ===, >, >>, >>>, <, <<, <<<, >=, >==, <=, <==
    if (priority >>> threshold){
        jmp emergency_handler;
    }
}
```

## 2. Modifying a conditional logic container

```vetra
@cl: "dispatch_rules".add{
    case 403: $ret "FORBIDDEN";
}
```

## 3. Evaluating conditional logic

```vetra
result = dispatch_rules.eval(code);
```

# LOGIC CONTAINERS

- **NOTE**: digital, boolean, and bitwise combinational logic gate containers.

## 1. Building a logic container for first time

```vetra
$log: $name <- "alu_logic"{
    # Bitwise and boolean operators: |, ||, &, &&, ^, ^^, ~, !
    out_and = in_a & in_b;
    out_or  = in_a | in_b;
    out_xor = in_a ^ in_b;
    out_not = ~in_a;
}
```

## 2. Modifying a logic container

```vetra
@log: "alu_logic".add{
    out_nand = ~(in_a & in_b);
}
```

## 3. Evaluating logic

```vetra
eval_out = alu_logic.compute(a <- 0xFF, b <- 0x0F);
```

# SIGNAL PROCESSING PIPELINES

- **NOTE**: FFT, continuous spectral processing, and filter pipelines.

## 1. Building a signal processing pipeline for first time

```vetra
$sig: $name <- "audio_fft_pipeline"{
    $sampling_rate: 48000;
    $window: "hanning";
    $points: 1024;
    $dtype: cmplx-float32;

    $filter: (type: "bandpass", low: 20.0, high: 20000.0);
    $transform: "fft";
}
```

## 2. Modifying a signal pipeline

```vetra
@sig: "audio_fft_pipeline".chg{
    $sampling_rate: 96000;
    $points: 2048;
}
```

## 3. Running a signal pipeline

```vetra
frequency_spectrum = audio_stream |> audio_fft_pipeline;
```

# MAIN EXECUTION BLOCK

- **NOTE**: dedicated entry point block for top-level file execution.

```vetra
$main{
    # Instantiating objects and binding functions
    obj = $cls:{Class_Name}(*args, **kwargs);
    func = $fn:{Function_Name}(*args, **kwargs);

    # Formatted printing and reference unpacking &(*args, **kwargs)
    fprint("obj-func = {obj.new_method(&(*args, **kwargs))}, function = {func(&(*argsv, **kwargsv))}\n", *(*args, **kwargs, *argsv, **kwargsv));
}
```

---

# 11. MULTI-SCALE ROUTINE HIERARCHY, CHANNELS, WORKER POOLS & MICROPROCESSOR PIPELINES

Vetra generalizes user-space concurrency into a five-tier routine construct family (`$hyperthread`, `$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine`) paired with first-class `$worker_pool`, `$chan<T>`, `$select`, and microprocessor-grade serial/parallel pipelines (`$pl`).

## 1. Multi-Scale Routine Declarations & Attribute Mutation
Every routine tier supports structural declaration, inline `$` field mutation, `@` annotation/namespace binding, and `$overload` versioning:

| Construct | Alias | Memory Frame | Typical Lifetime & Dispatch | Ideal Workload |
| :--- | :--- | :--- | :--- | :--- |
| **`$routine`** | Language Routine | Segmented `2 KB - 8 KB` `$vmem` stack | `~30-80 ns`, full stack unwinding | Blocking I/O, deep call trees, `$select` servers |
| **`$micro_routine`** | `$mrtn` | `128 B - 512 B` compiler `$struct` frame | `~5-15 ns`, stackless continuation | Million-scale connection & stream parsers |
| **`$nano_routine`** | `$nrtn` | `0 B` heap/stack (pinned GPR/SIMD regs) | `1-3 cycles`, `$tc` `$p0` bypass | Packet checksums, latch transforms, ALU micro-ops |
| **`$pico_routine`** | `$warp_routine` | Predicated mask bits (`k0-k7` / `P0-P15`) | `< 1 ns` lockstep lane execution | `SIME` SIMD vector lanes & GPU SIMT warps |

```vetra
# Language Routine ($routine): growable stack, Go-style channel orchestration
$routine: "session_orchestrator"($chan[Command] cmd_rx, $chan[Status] st_tx) {
    $stack_init: 4096;
    $preemptible: true;

    $var: Command c;
    while (c <- cmd_rx) {
        $var: u64 res <- ~> $micro_routine:"execute_cmd"(c);
        st_tx <- Status { $code: 200; $digest: res; };
    }
}

# Micro-Routine ($micro_routine / $mrtn): lowered to compact stackless $struct
$micro_routine: "execute_cmd"(Command cmd) -> u64 {
    $frame_limit: 256B;
    $var: u64 crc <- $await $nano_routine:"crc64_fast"(cmd.payload_ptr, cmd.len);
    $ret crc;
}

# Nano-Routine ($nano_routine / $nrtn): register-only zero-allocation quantum
$nano_routine: "crc64_fast"($tny-ptr ptr, u32 len) -> u64 {
    $regs_only: true;
    @tc_priority(p0);
    # Executes inside worker ALU/CRC port without stack push
    $ret hw_crc64(ptr, len);
}

# Pico/Warp Routine ($pico_routine): lockstep vector lane execution
$pico_routine: "mask_normalize"(f32x16 vec, m16 active_mask) -> f32x16 {
    @lane_predicated(active_mask);
    $ret vec * 0.00390625;
}
```

## 2. Structural Mutation, Overloading & Namespacing on Routines & Worker Pools
- `$` mutates live runtime properties (stack cap, `$tc` binding, priority); `@` annotates external hardware affinity or namespaces.

```vetra
@namespace: "net.dataplane"
$overload <- "2.1.0"
$worker_pool: "ingress_workers" {
    $hyperthreads: 16;
    $threads: 8;
    $queue_capacity: 65536;
    $steal_policy: "smt_first";
}

# Runtime $ property override on worker pool and routine
$"ingress_workers".$threads <- 12;
$"session_orchestrator".$stack_init <- 8192;
```

## 3. Pipelining Paradigms inside `# PIPELINES ($pl)`: None vs. Serial vs. Parallel Superscalar
Pipelines explicitly select `$pipelining: none | serial | parallel`:
1. **`$pipelining: none` (Unpipelined Monolithic)**: Zero latch overhead; item `N+1` starts only after item `N` commits.
2. **`$pipelining: serial` (Scalar In-Order Microprocessor Pipeline)**: Sequential `IF -> ID -> EX -> MEM -> WB` stages bridged by clocked `$latch` registers (`$forward` bypass enabled on RAW dependencies; `$stall` on load-use hazard; `$flush` on mispredicted branch).
3. **`$pipelining: parallel` (Superscalar Out-of-Order `W`-Wide Pipeline)**: Parallel `||>` multi-issue dispatch into reservation stations drained by `$worker_pool` routines and retired in strict order via `$rob`.

```vetra
$pl: ($name <- "superscalar_bulk_transform"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 8) {
    $tc: "bulk_tc_governor";
    $workers: "ingress_workers";
    $rob: ($entries <- 128; $commit_width <- 8; $precise_exceptions <- true);

    $stage: "IF"  <- $micro_routine:"batch_fetch"(input_ring)    |> $latch[IF_ID];
    $stage: "ID"  <- $nano_routine:"classify_op"()               |> $latch[ID_EX];
    $stage: "EX"  <- $worker_pool:"ingress_workers"              ||> $latch[EX_MEM];   # 8-wide parallel lanes
    $stage: "MEM" <- $micro_routine:"scatter_write"()            |> $latch[MEM_WB];
    $stage: "WB"  <- $rob_retire(output_ring);
}
```

---

# 12. PYTHON-STYLE `$@` DECORATORS FOR `$std::routines` CAPABILITY ATTACHMENT

All `$struct`, `$cls`, `$fn`, `$routine`, `$micro_routine`, `$nano_routine`, `$pl`, and `$stmac` constructs support stacked **`$@`** decorators matching Python's `@` bottom-up wrapping order (`outer(inner(target))`) using exports from the `$default` [`std-routines-library.md`](../std/core/std-routines-library.md):

```vetra
$@ TrafficControllerGovernor($high_watermark <- 85%, $low_watermark <- 30%)
$@ ParallelSuperscalarPipeline($width <- 8, $forwarding <- true)
$@ HyperthreadWorkerPool($hyperthreads <- 16, $tier <- MicroRoutine)
$fn:"bulk_process"(Arr[Packet:4096] pkts) -> Arr[Packet:4096] {
    $ret transform_packets(pkts);
}
```

---

# 13. CANONICAL `$struct: $state_*` INVARIANT FOR OBJECT, ROUTINE & PIPELINE STATE MACHINES

In strict compliance with the Vetra language specification, every state referenced inside any `$stmac` construct MUST be declared as an individual `$struct: $state_*` carrying strongly typed per-state fields:

```vetra
# Explicit State Struct Definitions (1 $struct: $state_* per state)
$struct: $state_scf_uninitialized { $type_id: u32; $vmem_tier: u8; }
$struct: $state_scf_constructed   { $self_ptr: u64; $vtable_hash: u64; $ref_count: u32; }
$struct: $state_scf_dispatched    { $routine_id: u64; $worker_lane: u16; $priority: u8; }
$struct: $state_scf_pipelined     { $stage_idx: u8; $latch_token: u64; $rob_slot: u16; }
$struct: $state_scf_suspended     { $continuation_ptr: u64; $await_chan_id: u32; }
$struct: $state_scf_finalized     { $dtor_status: i32; $reclaimed_bytes: u64; }

$stmac: $name <- "unified_construct_lifecycle_fsm" {
    $initial: $state_scf_uninitialized;
    $terminal: $state_scf_finalized;

    $state: $state_scf_uninitialized {
        $on: $ev_construct -> $state_scf_constructed {
            $action: { allocate_and_bind_vtable(); }
        }
    }
    $state: $state_scf_constructed {
        $on: $ev_invoke_routine  -> $state_scf_dispatched;
        $on: $ev_enter_pipeline  -> $state_scf_pipelined;
        $on: $ev_destroy         -> $state_scf_finalized;
    }
    $state: $state_scf_dispatched {
        $on: $ev_yield_await     -> $state_scf_suspended;
        $on: $ev_enter_pipeline  -> $state_scf_pipelined;
        $on: $ev_complete        -> $state_scf_constructed;
    }
    $state: $state_scf_pipelined {
        $on: $ev_rob_retire      -> $state_scf_constructed;
        $on: $ev_yield_await     -> $state_scf_suspended;
    }
    $state: $state_scf_suspended {
        $on: $ev_chan_ready      -> $state_scf_dispatched {
            $action: { resume_continuation_frame(); }
        }
    }
    $state: $state_scf_finalized {
        $entry: { invoke_drop_and_release_slab(); }
    }
}
```

---

# 14. TENSOR FUNCTIONS, RECEIVERS & CONTRACTION METHODS

Functions (`$fn`), classes (`$cls`), and structs (`$struct`) integrate seamlessly with the [Tensor Engine](../engines/tensor-engine.md) (`tensor-engine.md`):

1. **Tensor Function Signatures & Operators**:
   - Functions accept and return multi-dimensional tensors, evaluating `@` (matrix multiplication on 2D matrices or batched trailing 2 dimensions), `@*` / `*` (elementwise multiplication), `@@` (tensor product), `*@` (dot product), `$eigval`, `$eigvec`, `$diagconv` (virtual zero-memory diagonal view), and `$einsum` (parsed via the [Regex Parser Engine](../engines/regex-parser-engine.md)):

```vetra
$fn:"linear_projection"(Tensor[float32:3] X, Mat[float32] W, Vec[float32] bias) -> Tensor[float32:3] {
    # Batched GEMM on trailing 2 dimensions + elementwise bias broadcast
    $var: Tensor[float32:3] Y <- (X @ W) @* bias;
    $ret Y;
}

$fn:"spectral_diagonal_decompose"(Mat[float32] covariance) -> (Vec[float32], Mat[float32], Mat[float32]) {
    $var: Vec[float32] lams <- $eigval(covariance);   # Eigenvalues
    $var: Mat[float32] vecs <- $eigvec(covariance);   # Eigenvector modal matrix
    $var: Mat[float32] diag <- $diagconv(lams);       # Zero-memory virtual diagonal matrix
    $ret (lams, vecs, diag);
}

$fn:"attention_scaled_einsum"(Tensor[float32:4] Q, Tensor[float32:4] K, Tensor[float32:4] V) -> Tensor[float32:4] {
    # Einsum parsed via Regex Parser Engine and compiled into fused TensorCore micro-kernels
    $var: Tensor[float32:4] attn <- $einsum("bhqd,bhkd->bhqk", Q, K);
    $var: Tensor[float32:4] out  <- $einsum("bhqk,bhkd->bhqd", attn, V);
    $ret out;
}
```



---

# 15. FIRST-CLASS MATHEMATICAL CONTAINER GENERICS & RECEIVERS (`$vec`, `$mat`, `$tensor`, `$poly`)

Functions, structs, and classes declare parameterized signatures and receiver methods for the first-class mathematical containers ([`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)):

```vetra
# 1. Vector Transformations & Projections
$fn: "vector_orthogonal_projection"<T: Float, const N: usize>(
    $vec<T, N> u,
    $vec<T, N> v
) -> ($vec<T, N>, $vec<T, N>) {
    $var: proj <- (u *@ v / (v *@ v)) * v          # Projection of u onto v
    $var: rej  <- u - proj                         # Orthogonal rejection (perpendicular)
    $ret (proj, rej)
}

# 2. Matrix Linear System Solver & Inversion Receiver
$fn: "solve_linear_system"<T: Float, const N: usize>(
    $mat<T, N, N> A,
    $vec<T, N> b
) -> $vec<T, N> {
    $ret $solve(A, b)                          # Solves A * x = b via LU/Cholesky
}

# 3. Matrix Polynomial Receiver Method
$fn: "evaluate_matrix_poly"<T: Float, const N: usize>(
    $mat<T, N, N> A,
    $poly<T> P
) -> $mat<T, N, N> {
    $ret P(A)                                  # Evaluates P(A) -> $mat<T, N, N>
}

# 4. Tensor Multi-Head Attention Function
$fn: "scaled_dot_product_attention"<T: Float, const B: usize, const H: usize, const S: usize, const D: usize>(
    $tensor<T, [B, H, S, D]> Q,
    $tensor<T, [B, H, S, D]> K,
    $tensor<T, [B, H, S, D]> V,
    T scale
) -> $tensor<T, [B, H, S, D]> {
    $var: scores <- $einsum("bhqd,bhkd->bhqk", Q, K) * scale
    $var: weights <- scores.softmax(axis: -1)
    $var: context <- $einsum("bhqk,bhkd->bhqd", weights, V)
    $ret context
}
```


---

# 16. CLOSURES (`|args| -> Ret`), CAPTURE MODES & EXPLICIT LIFETIMES (`'a`, `'static`) (`GAP-CONV-15`, `GAP-CONV-16`)

## 1. Canonical Closure / Lambda Syntax & `$move` Capture (`GAP-CONV-15`)
- **Canonical Syntax**:
  - Full form: `[$capture_list] [$move] |param1: T1, param2: T2| -> Ret { body }`
  - Inferred / concise forms: `|x, y| { x + y }` or `|x| x * 2`
- **Capture Modes**:
  1. **Inferred Minimal Capture (Default)**: The compiler captures each free variable by the least-restrictive mode needed by `body`: `&T` (shared borrow) if only read, `&mut T` (exclusive borrow) if mutated, or `$move` if consumed/moved out.
  2. **`$move` Prefix**: `$move |args| -> Ret { ... }` forces all referenced outer bindings to be moved (or copied for `Copy` types) into the closure environment—required when the closure outlives the current stack frame (e.g., `$spawn` / `~>` or returned from a `$fn`).
  3. **Explicit Per-Variable Capture List**: `[&cfg, &mut acc, $move buf] |x| -> ...` explicitly pins capture mode per variable (`E2000`-range if a variable is used inconsistently with its declared capture mode).
- **Callable Trait Hierarchy (`$std::core`)**:
  - `FnOnce(Args...) -> R`: Consumes the closure (`self`) on invocation; implemented by **all** closures.
  - `FnMut(Args...) -> R`: Borrows `&mut self`; supertrait `FnOnce`; implemented by closures that do not move out of captured state.
  - `Fn(Args...) -> R`: Borrows `&self`; supertraits `FnMut + FnOnce`; implemented by read-only or non-capturing closures. Non-capturing closures also coerce to function pointers `$fn(Args...) -> R`.
- **Error Codes**: `E0382` (use of outer binding after `$move` capture), `E2000`-range (calling an `FnOnce` closure more than once; conflicting `&mut` borrow while closure is live), `E1000`-range (callable trait bound mismatch).

## 2. Explicit Lifetime Parameters (`'a`, `'static`) & Elision Rules (`GAP-CONV-16`)
- **Syntax**:
  - On functions: `$fn: "name"<'a, 'b: 'a>(&'a str x, &'b str y) -> &'a str { ... }` (`'b: 'a` means `'b` outlives `'a`).
  - On structs/classes: `$struct: SpanView<'a, T> { &'a [T] slice; uint32 tag; }`.
  - **`'static`**: Special lifetime spanning the entire program duration (string literals `"..."`, `$const` statics, and required by detached `$routine` / thread spawns).
- **Lifetime Elision Rules** (applied automatically when `'a` is omitted):
  1. Each elided input reference parameter receives a distinct fresh lifetime (`'0`, `'1`, ...).
  2. If there is **exactly one** input lifetime parameter, it is assigned to **all** elided output reference lifetimes.
  3. In `$mtd` methods, if `&self` or `&mut self` is present, its lifetime is assigned to all elided output reference lifetimes.
  - If an output reference lifetime remains ambiguous after Rules 1–3, compilation fails with `E2000`-range (`AmbiguousLifetimeElision`), requiring explicit `'a` annotations.
- **Dangling Reference Prevention**: Returning a reference to a local variable or passing a non-`'static` borrow into a `'static` bound is rejected at compile time with `E2000`-range (`DanglingLifetimeBorrow`).

```vetra
$use: $std::core::{Fn, FnMut, FnOnce};

# 1. Explicit lifetime on struct & function (GAP-CONV-16)
$struct: TextWindow<'a> {
    &'a str head;
    &'a str tail;
}

$fn: "pick_longer"<'a>(&'a str lhs, &'a str rhs) -> &'a str {
    if (lhs.len() >= rhs.len()) { $ret lhs; }
    $ret rhs;
}

# Elision Rule 2 applies automatically (single input ref -> output ref)
$fn: "first_line"(str &s) -> str & {
    $ret s.split_once("\n").0;
}

# 2. Closures, $move capture, and Fn/FnMut/FnOnce traits (GAP-CONV-15)
$fn: "apply_twice"<F: FnMut(int32) -> int32>(int32 init, F &mut step) -> int32 {
    $var: int32 v <- step(init);
    $ret step(v);
}

$fn: "closure_showcase"() -> int32 {
    $var: int32 factor <- 3;
    $var: int32 total  <- 0;

    # Fn closure (shared &factor borrow)
    $var: auto mul <- |int32 x| -> int32 { $ret x * factor; };

    # FnMut closure (exclusive &mut total borrow)
    $var: auto accum <- |int32 x| -> int32 {
        total += mul(x);
        $ret total;
    };

    $var: int32 res <- apply_twice(2, &mut accum);   # (2*3) + (6*3) = 24

    # $move closure owning a heap buffer for async/detached execution
    $var: str owned_tag <- str::from("worker-1");
    $var: auto printer <- $move || -> $void {
        println(owned_tag);                          # owned_tag moved into closure
    };
    printer();                                       # FnOnce / Fn invocation
    $ret res;
}
```

---

# 17. SUPPLEMENTAL REFERENCE: CLOSURES, ABI LAYOUT, CROSS-LANGUAGE COMPARISON & EDGE CASES

## 1. Cross-Language Struct, Class & Function Comparison

| Feature | Vetra | C (C23) | C++ (C++23) | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Value struct | `$struct` | `struct` | `struct` | `@dataclass` | `struct` | `record` |
| Polymorphic class | `$cls` (`$attr`, `$mtd`, `$cslf`/`$ins`) | manual | `class` | `class` | `struct` + `dyn Trait` | `class` |
| Function / method | `$fn` / `$mtd` | function | function / method | `def` | `fn` | method |
| Anonymous closure | `\|args\| -> Ret { ... }` (`$move`, `Fn`/`FnMut`/`FnOnce`) | None (func ptr) | `[=]` / `[&]` lambda | `lambda` / nested `def` | `\|x\| ...` / `move \|x\|` | `(x) -> ...` |
| Lifetime parameters | `'a`, `'static` + elision rules | None (manual) | C++26 `lifetimebound` | None (GC) | `'a`, `'static` + elision | None (GC) |
| Default & named args | `param <- default`, `name: val` | None | default args only | default + kwargs | None | None |
| Variadic args | `...any args` / typed pack | `<stdarg.h>` `...` | parameter pack `Args...` | `*args`, `**kwargs` | macros (`vec![]`) | `T... args` |
| Privacy / anti-dunder | `_` / `$_` (no inherit) / `_$` (internal) | `static` | `private` / `protected` | `_` / `__` | `pub` / private | `private` / `protected` |

## 2. Edge Cases, ABI Layout & Memory Rules
1. **Zero-Sized `$struct` (ZST)**: A `$struct` with zero fields (e.g., marker states `$struct: $state_empty {}`) has size `0` bytes and alignment `1`; arrays of ZSTs consume `0` bytes in `$vmem`.
2. **Closure Capture & `$borrow_checker`**: Capturing a `$own` value by move into a closure or `$async` routine makes the outer binding inaccessible (`E0382`); capturing `&mut` prevents concurrent borrows until the closure drops.
3. **Anti-Dunder Class Copy & Inheritance**: Instantiated object copy skips trailing `_$` members and raises `E0810` if accessed externally (`obj.foo_$`); child `$cls` inheritance blocks leading `$_` members with `E0809`.
4. **Tail-Call Optimization (TCO)**: Self-recursive tail calls in `$fn` and `$nano_routine` are lowered to jumps in `-O2`/`-O3` (`release`) when no `$drop` destructors remain active in the frame.

## 3. Testing & Cross-Links
- **Testing**: Test `$struct` field add/modify/remove, `$cls` inheritance with `_` vs `$_` vs `_$`, default/named arguments, and `$borrow_checker` diagnostics on moved captures.
- **Cross-Links**:
  - OOP & RTTI (`$typeid`, `vtable[-1]`): [`oop-and-meta-programming.md`](oop-and-meta-programming.md)
  - Dunder & anti-dunder rules: [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md)
  - Generics & templates: [`std-generics-and-templates-library.md`](../std/core/std-generics-and-templates-library.md)
