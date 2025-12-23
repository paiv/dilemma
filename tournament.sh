#!/bin/sh
JULIA_LOAD_PATH="src:" \
  julia -p 2 -- src/tournament.jl $*
