module Dilemma
    import Random

    export Move, Cooperate, Defect, Payoffs
    export AbstractPlayer, GameState, PlayerGameState
    export getscore, getmove!, play, play!, tournament

    @enum Move Cooperate=1 Defect=2

    const Payoffs = [3 0; 5 1;;; 3 5; 0 1]

    Base.show(io::IO, move::Move) =
        print(io, move == Cooperate ? "Cooperate" :
            move == Defect ? "Defect" : error(move))

    mutable struct PlayerGameState
        moves::Vector{Tuple{Move,Move}}
        score::Tuple{Int,Int}
    end

    mutable struct GameState
        rng::Random.AbstractRNG
        player1::PlayerGameState
        player2::PlayerGameState
    end

    PlayerGameState() = PlayerGameState(Tuple{Int,Int}[], (0,0))

    GameState(seed::Union{Integer,AbstractString,Nothing}=nothing) = GameState(Random.Xoshiro(seed))
    GameState(rng::Random.AbstractRNG) = GameState(rng, PlayerGameState(), PlayerGameState())

    getscore(moveA::Move, moveB::Move) =
        Tuple(Payoffs[Int(moveA), Int(moveB), [1,2]])

    abstract type AbstractPlayer end

    getname(player::AbstractPlayer) = first(Base.names(typeof(player).name.module))
    startgame!(player::AbstractPlayer, game::PlayerGameState) = nothing
    endgame!(player::AbstractPlayer, game::PlayerGameState) = nothing
    getmove!(rng::Random.AbstractRNG, player::AbstractPlayer, game::PlayerGameState) = error("AbstractPlayer")

    function play!(game::GameState, playerA::AbstractPlayer, playerB::AbstractPlayer; movelimit::Int=1)
        for _ in 1:movelimit
            a = getmove!(game.rng, playerA, game.player1)
            b = getmove!(game.rng, playerB, game.player2)
            x, y = getscore(a, b)
            push!(game.player1.moves, (a, b))
            push!(game.player2.moves, (b, a))
            game.player1.score = game.player1.score .+ (x, y)
            game.player2.score = game.player2.score .+ (y, x)
        end
        return (game.player1.moves[end], game.player1.score)
    end

    function play(player1::AbstractPlayer, player2::AbstractPlayer;
        seed::Union{Integer,AbstractString,Nothing}=nothing, movelimit::Int=100)
        game=GameState(seed)
        startgame!(player1, game.player1)
        startgame!(player2, game.player2)
        play!(game, player1, player2, movelimit=movelimit)
        endgame!(player1, game.player1)
        endgame!(player2, game.player2)
        return (game.player1.score, game)
    end

    function tournament(players::AbstractVector{AbstractPlayer};
        seed::Union{Integer,AbstractString,Nothing}=nothing, movelimit::Int=100)
        n = length(players)
        scores = zeros(Int, n, n)
        totalmoves = 0
        for i=1:n, j=1:n
            (x,y),game = play(players[i], players[j], seed=seed, movelimit=movelimit)
            k = length(game.player1.moves)
            totalmoves += k
            scores[i, j] += x
            scores[j, i] += y
        end
        return (scores, totalmoves)
    end
end
