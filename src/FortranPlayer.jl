module FortranPlayer

import Dilemma: Dilemma, Cooperate, Defect
import Distributed: @spawnat, Future, RemoteChannel
import Libdl
import Random

const libstrategies = "TourExec/bin/libstrategies.so"


abstract type PlayerCommand end

struct QuitGame <: PlayerCommand
    movecount::Int
    lastmove::NTuple{2,Dilemma.Move}
    score::NTuple{2,Int}
end

struct GetMove <: PlayerCommand
    movecount::Int
    lastmove::NTuple{2,Dilemma.Move}
    score::NTuple{2,Int}
    rand::Float32
end


abstract type PlayerResponse end

struct PlayerMove <: PlayerResponse
    move::Dilemma.Move
end

struct PlayerError <: PlayerResponse
    e::Exception
end


playerresponse(r::PlayerMove) = r.move
playerresponse(r::PlayerError) = throw(r.e)


mutable struct Player <: Dilemma.AbstractPlayer
    name::String
    worker::Int
    future::Future
    commands::RemoteChannel
    results::RemoteChannel
    function Player(name::AbstractString, worker::Int)
        f = Future()
        commands = RemoteChannel(()->Channel{PlayerCommand}(1))
        results = RemoteChannel(()->Channel{PlayerResponse}(1))
        new(name, worker, f, commands, results)
    end
end

function _play(func::Ptr, t::Int, lastmove::NTuple{2,Dilemma.Move},
    score::NTuple{2,Int}, r::Float32)
    x,y = Cint.(lastmove) .- 1
    u,v = Cint.(score)
    m = @ccall $func(y::Ref{Cint}, t::Ref{Cint}, u::Ref{Cint}, v::Ref{Cint},
        r::Ref{Cfloat}, x::Ref{Cint})::Cint
    Dilemma.Move(m + 1)
end


function _play(func::Ptr, cmd::GetMove)
    _play(func, cmd.movecount, cmd.lastmove, cmd.score, cmd.rand)
end

function _play(func::Ptr, cmd::QuitGame)
    nothing
end


function _playerloop(player::Player)
    try
        _playerloop!(player)
    catch e
        put!(player.results, PlayerError(e))
    end
end


function _playerloop!(player::Player)
    lib = Libdl.dlopen(libstrategies)
    fun = Libdl.dlsym(lib, lowercase(player.name * '_'))
    while true
        c = take!(player.commands)
        m = _play(fun, c)
        isnothing(m) && break
        put!(player.results, PlayerMove(m))
    end
    Libdl.dlclose(lib)
end

Dilemma.getname(player::Player) = player.name

function Dilemma.startgame!(player::Player, game::Dilemma.PlayerGameState)
    player.future = @spawnat player.worker _playerloop(player)
end

function Dilemma.endgame!(player::Player, game::Dilemma.PlayerGameState)
    t = 1+length(game.moves)
    lastmove = t > 1 ? game.moves[end] : (Cooperate, Cooperate)
    c = QuitGame(t, lastmove, game.score)
    put!(player.commands, c)
    wait(player.future)
end

function Dilemma.getmove!(rng::Random.AbstractRNG, player::Player, game::Dilemma.PlayerGameState)
    t = 1+length(game.moves)
    lastmove = t > 1 ? game.moves[end] : (Cooperate, Cooperate)
    r = rand(rng, Float32)
    c = GetMove(t, lastmove, game.score, r)
    put!(player.commands, c)
    take!(player.results) |> playerresponse
end

end
