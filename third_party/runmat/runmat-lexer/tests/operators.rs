use runmat_lexer::{tokenize, Token};

#[test]
fn logical_and_elementwise_operators() {
    let src = "a && b || c & d | e ~f";
    assert_eq!(
        tokenize(src),
        vec![
            Token::Ident,
            Token::AndAnd,
            Token::Ident,
            Token::OrOr,
            Token::Ident,
            Token::And,
            Token::Ident,
            Token::Or,
            Token::Ident,
            Token::Tilde,
            Token::Ident,
        ]
    );
}

#[test]
fn dot_plus_and_dot_minus_split() {
    let src = "1 .+ 2 .- 3";
    assert_eq!(
        tokenize(src),
        vec![
            Token::Integer,
            Token::Dot,
            Token::Plus,
            Token::Integer,
            Token::Dot,
            Token::Minus,
            Token::Integer,
        ]
    );
}

#[test]
fn trailing_dot_float_does_not_swallow_elementwise_operator() {
    // `2.*y` must lex as integer 2 followed by `.*`, not float `2.` followed by `*`.
    assert_eq!(
        tokenize("2.*y"),
        vec![Token::Integer, Token::DotStar, Token::Ident]
    );
    assert_eq!(
        tokenize("x.^2.*y"),
        vec![
            Token::Ident,
            Token::DotCaret,
            Token::Integer,
            Token::DotStar,
            Token::Ident,
        ]
    );
    assert_eq!(
        tokenize("3./4"),
        vec![Token::Integer, Token::DotSlash, Token::Integer]
    );
    assert_eq!(
        tokenize("2.^2"),
        vec![Token::Integer, Token::DotCaret, Token::Integer]
    );
    // A genuine trailing-dot literal not followed by an operator stays a single float token.
    assert_eq!(tokenize("x = 2."), vec![Token::Ident, Token::Assign, Token::Float]);
}

#[test]
fn elementwise_mul_div_pow_tokens() {
    let src = ".* ./ .\\ .^";
    assert_eq!(
        tokenize(src),
        vec![
            Token::DotStar,
            Token::DotSlash,
            Token::DotBackslash,
            Token::DotCaret
        ]
    );
}
