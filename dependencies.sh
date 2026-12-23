#!/bin/sh

#Project dependencies file
#Final authority on what's required to fully build the project

# byond version CI, Docker and builds use. Minimums live in code/_compile_options.dm.
export BYOND_MAJOR=516
export BYOND_MINOR=1694

#rust_g git tag
export RUST_G_VERSION=7.1.0

#node version
export NODE_VERSION=18
export NODE_VERSION_PRECISE=18.13.0

# SpacemanDMM git tag
export SPACEMAN_DMM_VERSION=suite-1.11

# Python version for mapmerge and other tools
export PYTHON_VERSION=3.11.0

# Auxmos git tag
export AUXMOS_VERSION=v0.2.11

# Extools git tag
export EXTOOLS_VERSION=v0.0.7
