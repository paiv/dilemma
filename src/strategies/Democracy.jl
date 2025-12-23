module Democracy
    import Dilemma: Dilemma, Cooperate, Defect
    import Random

    struct Player <: Dilemma.AbstractPlayer end

    Dilemma.getname(player::Player) = "Dems"

    function Dilemma.getmove!(rng::Random.AbstractRNG, player::Player,
        game::Dilemma.PlayerGameState)
        t = 1 + length(game.moves)
        t <= 2 && return Cooperate
        if mod(t, 1:16) <= 8
            a,b = game.score
            if a+5 >= b
                Cooperate
            else
                all(b == Defect for (_,b) in game.moves[end-1:end]) ?
                    Defect : Cooperate
            end
        else
            all(b == Cooperate for (_,b) in game.moves[end-1:end]) ?
                Defect : last(game.moves[end])
        end
    end
end
