import Distributed: Distributed, @everywhere
@everywhere import Dilemma
@everywhere import FortranPlayer

include("strategies.jl")

function tournament(players::AbstractVector{<:Dilemma.AbstractPlayer},
    opponents::AbstractVector{<:Dilemma.AbstractPlayer}; seed::Any=nothing)
    movelimit = [63,77,151,156,308]
    n, m = length(players), length(opponents)
    scores = zeros(Int, n, m)
    totalmoves = 0
    for i=1:n, j=1:m
        p1, p2 = players[i], opponents[j]
        @info Dilemma.getname.((p1, p2))
        for q=movelimit
            (x,y),game = Dilemma.play(p1, p2, seed=seed, movelimit=q)
            k = length(game.player1.moves)
            totalmoves += k
            scores[i, j] += x
        end
    end
    return (scores, totalmoves)
end

const OriginalPlayers = [
    "K92R", "K61R", "K42R", "K49R", "K44R",
    "K60R", "K41R", "K75R", "K84R", "K32R",
    "K35R", "K68R", "K72R", "K46R", "K83R",
    "K47R", "K64R", "K51R", "K78R", "K66R",
    "K58R", "K88R", "K31R", "K90R", "K39R",
    "K79R", "K67R", "K86R", "K69R", "K91R",
    "K57R", "K70R", "K85R", "K38R", "K40R",
    "K80R", "K37R", "K56R", "K43R", "K59R",
    "K73R", "K55R", "K81R", "K87R", "K53R",
    "K76R", "K65R", "K52R", "K82R", "K45R",
    "K62R", "K34R", "K48R", "K50R", "K77R",
    "K89R", "K63R", "K54R", "K33R", "K71R",
    "K74R", "K93R", "K36R",
]

const OriginalOpponents = [
    "KTitForTatC",
    "KTF2TC",
    "KRandomC",
    "KPavlovC",
]


abstract type AppPlayer end

struct JuliaAppPlayer <: AppPlayer
    t::DataType
end

struct FortranAppPlayer <: AppPlayer
    s::AbstractString
end

function tryresolveplayer(p::AbstractString)
    s = Symbol(p)
    m = AppPlayer.name.module
    !hasproperty(m, s) && return
    k = getproperty(m, s)
    n = getproperty(k, :Player)
end


const _usage = "usage: tournament.jl [--seed SEED] [-a] [PLAYER...]\n"

const _help_page = """
usage: tournament.jl [--seed SEED] [-a] [PLAYER...]

Run a tournament of dilemma players.

positional arguments:
    PLAYER          player module or the name of one of the original
                    Fortran players

options:
    -a,--all-original
                    include all original Fortran players
    --seed          seed the random number generator
    -h              this help page
"""

function argerror(message)
    print(stderr, _usage)
    error(message)
end


function parseargs(args)
    seed::Any = nothing
    all_original = false
    players = AppPlayer[]
    state = :ARG
    for arg in args
        if state == :ARG
            if startswith(arg, "-")
                if arg == "-h" || arg == "--help"
                    print(_help_page); exit()
                elseif arg == "--seed"
                    state = :SEED
                elseif arg == "-a" || arg == "--all-original"
                    all_original = true
                else
                    argerror("unknown option: $arg")
                end
            else
                k = uppercase(arg)
                if k in OriginalPlayers
                    push!(players, FortranAppPlayer(k))
                elseif arg in OriginalOpponents
                    push!(players, FortranAppPlayer(arg))
                else
                    s = tryresolveplayer(arg)
                    isnothing(s) && argerror("unknown player: $arg")
                    push!(players, JuliaAppPlayer(s))
                end
            end
        elseif state == :SEED
            seed = all(isdigit, arg) ? parse(Int, arg) : arg
            state = :ARG
        end
    end
    return (; seed, all_original, players)
end


function createplayer(name::JuliaAppPlayer; worker::Int)
    name.t()
end

function createplayer(name::FortranAppPlayer; worker::Int)
    FortranPlayer.Player(name.s, worker)
end


function createplayers(names::AbstractVector{AppPlayer}, original::Bool; worker::Int)
    chosen = original ? [FortranAppPlayer.(OriginalPlayers); names] : names
    createplayer.(chosen, worker=worker)
end


function @main(args)
    opts = parseargs(args)
    !isnothing(opts.seed) && (@show opts.seed)

    if opts.all_original || any(p isa FortranAppPlayer for p in opts.players)
        Distributed.nworkers() < 2 && error("Fortran player require isolation")
    end
    ws = Distributed.workers()

    players = createplayers(opts.players, opts.all_original, worker=first(ws))
    opponents = createplayers(opts.players, opts.all_original, worker=last(ws))
    names = Dilemma.getname.(players)

    @info "running the tournament..."
    results, totalmoves = tournament(players, opponents, seed=opts.seed)
    score = sum.(eachrow(results))
    ix = sort(keys(score), by=i->score[i], rev=true)
    ns, sc = names[ix], score[ix]
    ts = 0
    println("rank\tname\tpoints\taverage\tid")
    for i in 1:length(ix)
        ts += sc[i]
        pj = findfirst(==(ns[i]), OriginalPlayers)
        isnothing(pj) && (pj = "-")
        s = round(sc[i] / (totalmoves / length(ix)), digits=3)
        println("$i\t$(ns[i])\t$(sc[i])\t$(s)\t$(pj)")
    end
    @info "Total $totalmoves moves, $ts points"
    return 0
end
