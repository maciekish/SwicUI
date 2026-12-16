local check = dofile("tests/coverage.lua")
check("SwicUI", {"tests/run.lua","tests/inline.lua","tests/motion.lua","tests/actions.lua"})
