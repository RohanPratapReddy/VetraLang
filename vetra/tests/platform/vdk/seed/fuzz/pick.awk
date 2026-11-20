# pick.awk : print a pseudo-random integer in [0, N) for seed S (used by run.sh to choose corpus files)
BEGIN { srnd(S); print rnd(N) }
