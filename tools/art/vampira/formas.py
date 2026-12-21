# A Condessa e o morcego dela. Os outros scripts recebem CRIATURA = "vampira" e FORMA = "Vampira" ou "Morcego".
CRUA = "Meshy Vampira"
CENA = "TDVR Vampira"
TUDO = {
    "Vampira": {"meshy": "Meshy_Vampira", "tris": 9500, "tris_cabeca": 2200, "giro": 35, "cabeca": 0.74, "jogo": "vampire", "prefixo": "vam_", "tinta": "vampira", "lascas": 3000,
        # Veio com três braços: sai o caído do lado esquerdo e fica o da mão erguida.
        "corta": [((0.272, -0.131, 0.175), (0.285, -0.150, 0.03), 0.058), ((0.285, -0.150, 0.03), (0.285, -0.170, -0.11), 0.056)]},
    # Vem em grupo: bem mais leve.
    "Morcego": {"meshy": "Meshy_Morcego", "tris": 3400, "tris_cabeca": 900, "giro": 5, "cabeca": 0.12, "cabeca_x": 0.27, "jogo": "vampire_bat", "prefixo": "mor_", "tinta": "vampira_morcego"},
}
CASA = "C:/MyProjects/TDVR/"
ARTE = CASA + "tools/art/vampira/"
OBRA = CASA + "build/vampira/"
