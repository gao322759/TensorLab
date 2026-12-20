| point | x | func | ML R2026a | now: shim on frozen base | A) shim removed, kernel=A(mod360) | C) shim removed, kernel=C(abs+quadrant) | C) shim kept, kernel=C |
|---|---|---|---|---|---|---|---|
| Q1 | 0 | secd | 1 | see compare-shim | 1 OK | 1 OK | 1 OK |
| Q1 | 0 | cscd | Inf | see compare-shim | Inf OK | Inf OK | Inf OK |
| Q1 | 0 | cotd | Inf | see compare-shim | Inf OK | Inf OK | Inf OK |
| Q2 | -0 | secd | 1 | see compare-shim | 1 OK | 1 OK | 1 OK |
| Q2 | -0 | cscd | -Inf | see compare-shim | -Inf OK | -Inf OK | -Inf OK |
| Q2 | -0 | cotd | -Inf | see compare-shim | -Inf OK | -Inf OK | -Inf OK |
| Q3 | 90 | secd | Inf | see compare-shim | Inf OK | Inf OK | Inf OK |
| Q3 | 90 | cscd | 1 | see compare-shim | 1 OK | 1 OK | 1 OK |
| Q3 | 90 | cotd | 0 | see compare-shim | 0 OK(+0) | 0 OK(+0) | 0 OK(+0) |
| Q4 | 270 | secd | Inf | see compare-shim | Inf OK | Inf OK | Inf OK |
| Q4 | 270 | cscd | -1 | see compare-shim | -1 OK | -1 OK | -1 OK |
| Q4 | 270 | cotd | -0 | see compare-shim | -0 OK(-0) | -0 OK(-0) | 0 FAIL-sign |
| Q5 | -270 | secd | Inf | see compare-shim | Inf OK | Inf OK | Inf OK |
| Q5 | -270 | cscd | 1 | see compare-shim | 1 OK | 1 OK | 1 OK |
| Q5 | -270 | cotd | 0 | see compare-shim | 0 OK(+0) | 0 OK(+0) | 0 OK(+0) |
| Q6 | 180 | secd | -1 | see compare-shim | -1 OK | -1 OK | -1 OK |
| Q6 | 180 | cscd | Inf | see compare-shim | Inf OK | Inf OK | Inf OK |
| Q6 | 180 | cotd | -Inf | see compare-shim | -Inf OK | -Inf OK | -Inf OK |
| Q7 | -180 | secd | -1 | see compare-shim | -1 OK | -1 OK | -1 OK |
| Q7 | -180 | cscd | -Inf | see compare-shim | -Inf OK | -Inf OK | -Inf OK |
| Q7 | -180 | cotd | Inf | see compare-shim | Inf OK | Inf OK | Inf OK |
| Q8 | 360 | secd | 1 | see compare-shim | 1 OK | 1 OK | 1 OK |
| Q8 | 360 | cscd | Inf | see compare-shim | Inf OK | Inf OK | Inf OK |
| Q8 | 360 | cotd | Inf | see compare-shim | Inf OK | Inf OK | Inf OK |
| Q9 | -360 | secd | 1 | see compare-shim | 1 OK | 1 OK | 1 OK |
| Q9 | -360 | cscd | -Inf | see compare-shim | -Inf OK | -Inf OK | -Inf OK |
| Q9 | -360 | cotd | -Inf | see compare-shim | -Inf OK | -Inf OK | -Inf OK |
| Q10 | 1000000 | secd | 5.7587704831436337 | see compare-shim | 5.758770483143631 OK | 5.7587704831436337 OK | 5.7587704831436337 OK |
| Q10 | 1000000 | cscd | -1.0154266118857451 | see compare-shim | -1.0154266118857451 OK | -1.0154266118857451 OK | -1.0154266118857451 OK |
| Q10 | 1000000 | cotd | -0.17632698070846495 | see compare-shim | -0.17632698070846506 OK | -0.17632698070846498 OK | -0.17632698070846498 OK |
| Q11 | 1000000000 | secd | 5.7587704831436337 | see compare-shim | 5.758770483143631 OK | 5.7587704831436337 OK | 5.7587704831436337 OK |
| Q11 | 1000000000 | cscd | -1.0154266118857451 | see compare-shim | -1.0154266118857451 OK | -1.0154266118857451 OK | -1.0154266118857451 OK |
| Q11 | 1000000000 | cotd | -0.17632698070846495 | see compare-shim | -0.17632698070846506 OK | -0.17632698070846498 OK | -0.17632698070846498 OK |
| Q12 | 1000000000000 | secd | 5.7587704831436337 | see compare-shim | 5.758770483143631 OK | 5.7587704831436337 OK | 5.7587704831436337 OK |
| Q12 | 1000000000000 | cscd | -1.0154266118857451 | see compare-shim | -1.0154266118857451 OK | -1.0154266118857451 OK | -1.0154266118857451 OK |
| Q12 | 1000000000000 | cotd | -0.17632698070846495 | see compare-shim | -0.17632698070846506 OK | -0.17632698070846498 OK | -0.17632698070846498 OK |
| Q13 | 1000000000000000 | secd | 5.7587704831436337 | see compare-shim | 5.758770483143631 OK | 5.7587704831436337 OK | 5.7587704831436337 OK |
| Q13 | 1000000000000000 | cscd | -1.0154266118857451 | see compare-shim | -1.0154266118857451 OK | -1.0154266118857451 OK | -1.0154266118857451 OK |
| Q13 | 1000000000000000 | cotd | -0.17632698070846495 | see compare-shim | -0.17632698070846506 OK | -0.17632698070846498 OK | -0.17632698070846498 OK |
| Q14 | 10000000000000000 | secd | 5.7587704831436337 | see compare-shim | 5.758770483143631 OK | 5.7587704831436337 OK | 5.7587704831436337 OK |
| Q14 | 10000000000000000 | cscd | -1.0154266118857451 | see compare-shim | -1.0154266118857451 OK | -1.0154266118857451 OK | -1.0154266118857451 OK |
| Q14 | 10000000000000000 | cotd | -0.17632698070846495 | see compare-shim | -0.17632698070846506 OK | -0.17632698070846498 OK | -0.17632698070846498 OK |
| Q15 | 89.999999999899998 | secd | 572947570131.58057 | see compare-shim | 572956950454.79773 FAIL rel=1.6372044679426502E-05 | 572947570131.58057 OK | 572947570131.58057 OK |
| Q15 | 89.999999999899998 | cscd | 1 | see compare-shim | 1 OK | 1 OK | 1 OK |
| Q15 | 89.999999999899998 | cotd | 1.7453603996790569e-12 | see compare-shim | 1.7453318250284372E-12 FAIL rel=1.6371776639931049E-05 | 1.7453603996790571E-12 OK | 1.7453603996790571E-12 OK |
| Q16 | 180.00000000009999 | secd | -1 | see compare-shim | -1 OK | -1 OK | -1 OK |
| Q16 | 180.00000000009999 | cscd | -573029000997.14783 | see compare-shim | -573082662820.9259 FAIL rel=9.3645912658342511E-05 | -573029000997.14783 OK | -573029000997.14783 OK |
| Q16 | 180.00000000009999 | cotd | 573029000997.14783 | see compare-shim | 573082662820.9259 FAIL rel=9.3645912658342511E-05 | 573029000997.14783 OK | 573029000997.14783 OK |
