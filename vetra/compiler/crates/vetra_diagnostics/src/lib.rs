use std::fmt;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct Span {
    pub line: usize,
    pub column: usize,
    pub offset: usize,
    pub len: usize,
}

impl Span {
    pub fn new(line: usize, column: usize, offset: usize, len: usize) -> Self {
        Self { line, column, offset, len }
    }

    pub fn synthetic() -> Self {
        Self { line: 1, column: 1, offset: 0, len: 1 }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Severity {
    Fatal,
    Error,
    Warning,
    Note,
}

impl fmt::Display for Severity {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Severity::Fatal => write!(f, "fatal error"),
            Severity::Error => write!(f, "error"),
            Severity::Warning => write!(f, "warning"),
            Severity::Note => write!(f, "note"),
        }
    }
}

/// Canonical Vetra Compiler Diagnostic Codes aligned with:
/// - `docs/error-handling-and-diagnostics.md` (`E0001`–`E5999`)
/// - `docs/dunder-variables-and-special-identifiers.md` (`E0801`–`E0810`)
/// - `docs/imports-and-exports.md` (`ERR_MOD_501`, `WARN_MOD_401`)
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DiagCode {
    // E0001-E0799 Lexical & Parse
    E0001LexError,
    E0002ParseError,
    // E0382 Borrow / Ownership
    E0382UseAfterMove,
    // E0801-E0810 Phase-0 Engine Dunder & Class Anti-Dunder Rules
    E0801DunderInFunction,
    E0802DunderInClass,
    E0803DunderInStructOrTrait,
    E0804DunderDuplicateOrAlias,
    E0805UnregisteredDunder,
    E0806DunderLengthExceeded,
    E0807ForbiddenLegacyDunder,
    E0808DunderNormalUsageViolation,
    E0809ForbiddenDollarUnderInherit,
    E0810ForbiddenUnderDollarObjectCall,
    // E4001 State Machine Invariant
    E4001StateStructInvariant,
    // Module Export Guards
    ErrMod501ForbiddenDunderExport,
    WarnMod401ExportPrivateSymbol,
    // E5001 Codegen / Target
    E5001UnsupportedTargetOp,
}

impl DiagCode {
    pub fn code_str(self) -> &'static str {
        match self {
            Self::E0001LexError => "E0001",
            Self::E0002ParseError => "E0002",
            Self::E0382UseAfterMove => "E0382",
            Self::E0801DunderInFunction => "E0801",
            Self::E0802DunderInClass => "E0802",
            Self::E0803DunderInStructOrTrait => "E0803",
            Self::E0804DunderDuplicateOrAlias => "E0804",
            Self::E0805UnregisteredDunder => "E0805",
            Self::E0806DunderLengthExceeded => "E0806",
            Self::E0807ForbiddenLegacyDunder => "E0807",
            Self::E0808DunderNormalUsageViolation => "E0808",
            Self::E0809ForbiddenDollarUnderInherit => "E0809",
            Self::E0810ForbiddenUnderDollarObjectCall => "E0810",
            Self::E4001StateStructInvariant => "E4001",
            Self::ErrMod501ForbiddenDunderExport => "ERR_MOD_501",
            Self::WarnMod401ExportPrivateSymbol => "WARN_MOD_401",
            Self::E5001UnsupportedTargetOp => "E5001",
        }
    }

    pub fn symbolic_name(self) -> &'static str {
        match self {
            Self::E0001LexError => "E_LEX_INVALID_TOKEN",
            Self::E0002ParseError => "E_PARSE_SYNTAX",
            Self::E0382UseAfterMove => "E_USE_OF_MOVED_VALUE",
            Self::E0801DunderInFunction => "E_DUNDER_IN_FUNCTION",
            Self::E0802DunderInClass => "E_DUNDER_IN_CLASS",
            Self::E0803DunderInStructOrTrait => "E_DUNDER_IN_STRUCT_OR_TRAIT",
            Self::E0804DunderDuplicateOrAlias => "E_DUNDER_DUPLICATE_OR_ALIAS",
            Self::E0805UnregisteredDunder => "E_UNREGISTERED_DUNDER",
            Self::E0806DunderLengthExceeded => "E_DUNDER_LENGTH_EXCEEDED",
            Self::E0807ForbiddenLegacyDunder => "E_FORBIDDEN_LEGACY_DUNDER",
            Self::E0808DunderNormalUsageViolation => "E_DUNDER_NORMAL_USAGE_VIOLATION",
            Self::E0809ForbiddenDollarUnderInherit => "E_FORBIDDEN_DOLLAR_UNDER_INHERIT",
            Self::E0810ForbiddenUnderDollarObjectCall => "E_FORBIDDEN_UNDER_DOLLAR_OBJECT_CALL",
            Self::E4001StateStructInvariant => "E_STMAC_STATE_STRUCT_REQUIRED",
            Self::ErrMod501ForbiddenDunderExport => "E_FORBIDDEN_DUNDER_EXPORT",
            Self::WarnMod401ExportPrivateSymbol => "W_EXPORT_PRIVATE_SYMBOL",
            Self::E5001UnsupportedTargetOp => "E_UNSUPPORTED_TARGET_OP",
        }
    }
}

#[derive(Debug, Clone)]
pub struct Diagnostic {
    pub code: DiagCode,
    pub severity: Severity,
    pub file: String,
    pub span: Span,
    pub message: String,
    pub help: Option<String>,
}

impl Diagnostic {
    pub fn fatal(code: DiagCode, file: impl Into<String>, span: Span, msg: impl Into<String>) -> Self {
        Self {
            code,
            severity: Severity::Fatal,
            file: file.into(),
            span,
            message: msg.into(),
            help: None,
        }
    }

    pub fn warning(code: DiagCode, file: impl Into<String>, span: Span, msg: impl Into<String>) -> Self {
        Self {
            code,
            severity: Severity::Warning,
            file: file.into(),
            span,
            message: msg.into(),
            help: None,
        }
    }

    pub fn with_help(mut self, help: impl Into<String>) -> Self {
        self.help = Some(help.into());
        self
    }

    pub fn format_human(&self, source: Option<&str>) -> String {
        let mut out = format!(
            "{}[{} / {}]: {}\n  --> {}:{}:{}\n",
            self.severity,
            self.code.code_str(),
            self.code.symbolic_name(),
            self.message,
            self.file,
            self.span.line,
            self.span.column
        );
        if let Some(src) = source {
            if let Some(line_str) = src.lines().nth(self.span.line.saturating_sub(1)) {
                let carets = "^".repeat(self.span.len.max(1));
                let pad = " ".repeat(self.span.column.saturating_sub(1));
                out.push_str(&format!(
                    "   |\n{:>3} | {}\n   | {}{}\n",
                    self.span.line, line_str, pad, carets
                ));
            }
        }
        if let Some(ref h) = self.help {
            out.push_str(&format!("   = help: {}\n", h));
        }
        out
    }
}

#[derive(Debug, Default, Clone)]
pub struct DiagnosticBag {
    pub items: Vec<Diagnostic>,
}

impl DiagnosticBag {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn push(&mut self, diag: Diagnostic) {
        self.items.push(diag);
    }

    pub fn has_errors(&self) -> bool {
        self.items
            .iter()
            .any(|d| matches!(d.severity, Severity::Fatal | Severity::Error))
    }

    pub fn render_all(&self, source: Option<&str>) -> String {
        self.items
            .iter()
            .map(|d| d.format_human(source))
            .collect::<Vec<_>>()
            .join("\n")
    }
}

