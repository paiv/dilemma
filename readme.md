Tit for Tat
==
and other strategies from Robert Axelrod's book
The Evolution of Cooperation

[![standwithukraine](docs/StandWithUkraine.svg)](https://ukrainewar.carrd.co/)


Round 2
--
Described in the chapter 2 of the book, round 2 was the tournament between
63 original strategies. Source Fortran code was preserved on
[Axelrod's home page](https://websites.umich.edu/~axe/research/Software/CC/CC2.html).
We are using the version of that code maintained at [TourExec](https://github.com/Axelrod-Python/TourExec) project.

To run the tournament, compile original Fortran players:
```
(cd TourExec && make)
```

then use the `tournament.sh` script:
```
./tournament.sh -a [--seed SEED]
```

To play only a selection of strategies, provide their original Fortran names:
```
./tournament.sh k92r [k61r...] [--seed SEED]
```


Custom players
--
To add new players, follow the code structure of samples in `src/strategies`,
and add a reference to `src/strategies.jl`.

To run new players, pass their names to the `tournament.sh` script:
```
./tournament.sh Player [Player...] [--seed SEED]
```
