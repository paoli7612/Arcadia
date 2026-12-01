return {
  name = "anna",
  display = "Anna",
  quests = {
    {
      name = "eroe",
      title = "Una buona notizia",
      requires = "grotta",
      level_required = 1,
      completed = false,
      started = false,
      state = 1,
      chat = {
        start = {
          "La grotta e' libera? Davvero?",
          "Allora e' tutto vero quello che si dice di te!"
        },
        state = {
          "La grotta e' libera? Davvero?"
        },
        quit = {
          "Da quando sono arrivati i banditi il villaggio era tagliato fuori da tutto.",
          "Ora i mercanti torneranno, e forse anche chi se n'era andato. Grazie, a nome di tutti.",
          "Questa spada era di mio padre, capitano delle guardie. Ora e' tua.",
          "La tua prima avventura ad Arcadia finisce qui. Il resto del mondo e' ancora in costruzione: torna presto!"
        }
      },
      purpose = {
        talk = {},
        mission = {
          {quest = "grotta", label = "Libera la grotta", completed = false}
        }
      },
      reward = {
        money = 20,
        exp = 40,
        items = {"B0001"}
      }
    }
  },
  speak = {
    {"Io sono Anna. Questo villaggio era pieno di gente, una volta."},
    {"Hai visto il mio gatto? Si mette sempre nei guai."},
    {"Mia sorella Emily abita vicino a Steve. Non la vedo da quando la strada e' diventata pericolosa."},
  }
}
