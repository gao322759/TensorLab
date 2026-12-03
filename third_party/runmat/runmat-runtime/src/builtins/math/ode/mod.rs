
//! Ordinary differential equation solvers.

pub(crate) mod common;
pub mod decic;
pub mod deval;
pub mod ode113;
pub mod ode15i;
pub mod ode15s;
pub mod ode23;
pub mod ode23s;
pub mod ode23t;
pub mod ode23tb;
pub mod ode45;
pub mod ode78;
pub mod ode89;
pub mod odextend;
pub(crate) mod extrapolation;
pub(crate) mod type_resolvers;
