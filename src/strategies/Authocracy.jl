module Authocracy
    import Dilemma: Dilemma, Cooperate, Defect
    import Random

    struct Player <: Dilemma.AbstractPlayer end

    Dilemma.getname(player::Player) = "Auth"

    function Dilemma.getmove!(rng::Random.AbstractRNG, player::Player,
        game::Dilemma.PlayerGameState)
        t = 1 + length(game.moves)
        t <= 2 && return Cooperate
        if mod(t, 1:24) <= 2
            all(b == Defect for (_,b) in game.moves[end-1:end]) ?
                Defect : Cooperate
        else
            all(b == Cooperate for (_,b) in game.moves[end-1:end]) ?
                Cooperate : Defect
        end
    end
end
