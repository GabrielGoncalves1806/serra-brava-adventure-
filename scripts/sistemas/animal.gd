extends Node3D
class_name Animal
# Bicho solto pela ilha: anda com o mesmo corpo do jogador, decide o que fazer e apanha.

signal morreu(animal: Animal)

enum Estado { PASTA, ANDA, FOGE, ATACA, ATENTO }

const MEDO := 5.8        # a que distância coelho e cervo disparam
const SOSSEGA := 11.0    # e a que distância param de correr
const BRABEZA_S := 12.0  # quanto dura a raiva do javali
const EMPURRAO_S := 0.18
const PISCA_S := 0.07
const CLARAO := 0.14     # do branco da pancada, na pele inteira: igual ao que as peças mostram
const ESPACO := 1.2     # m que dois bichos deixam entre si, de meio a meio
const ABRE := 6.0        # m/s com que se afastam
const INCLINA_S := 0.32
const BANDO_M := 14.0    # de quão longe ainda conta como o mesmo bando brigando
const UM_A_CADA := 3     # tantos no bando pra cada um que bate ao mesmo tempo
const RODA_M := 3.9      # a que distância rodeiam os que esperam
const RODA := 2.3        # m/s
const DISPARA_S := 4.0   # cervo e coelho, flechados ou com uma passando perto: correm isto sem olhar pra trás
const ALVEJADO_S := 12.0 # depois de uma flecha, quanto ele repara se dá pra chegar em quem atira
const DESISTE_S := 2.0   # e quanto tenta, sem conseguir
const SOME_S := 7.0      # aí corre pra longe por este tempo
const LEMBRA_S := 20.0   # e, se levar outra de lá, nem tenta
const SOLTO_S := 4.0     # saiu da teia: por este tempo ela não pega de novo
const EMBAIXO := 7.5     # m: já está no pé de quem subiu, ou rodeando
const JEITOS := {Atencao.Fase.DESCONFIA: "alerta", Atencao.Fase.ENCARA: "ameaca", Atencao.Fase.BRAVO: "", Atencao.Fase.PROCURA: "procura"}
const VIVOS := ["lobo", "javali", "cervo", "coelho"]  # os de pele inteira: ver `_corpo_de`. Os outros são de peças, e cada classe monta as suas
const BOIANDO := 2.4         # m/s de quem caiu na água, indo pra beira
const MARGEM := 12           # m em que procura ela
const POSE_PERTO := 17.0     # m da câmera em que a pose é feita todo quadro; daí em diante, um em cada dois
const POSE_CALMO := 5.0    # parado e em paz, já daqui um em cada dois: só respira e mexe a orelha
const POSE_LONGE := 32.0     # e daqui, um em cada três
const POSE_BEIRA := 2.5     # m fora da tela em que ainda se faz: a sombra e o rabo entram antes dele
const POSE_SUMIU_S := 0.3    # sem pose por este tempo, volta já de pé no lugar, sem andar até lá
const COCHILA_DE := 30.0     # m de quem está mais perto
const COCHILA_BEIRA := 8.0   # m fora da tela
const COCHILA_OLHA := 0.25   # s
# passeio e corrida em m/s; arisco = foge do jogador; carne = quantas solta; olho: ver Atencao; golpe: ver Ataque; firme = golpe forte não interrompe o dele; raros = {item: chance}: ver Raros
# pista = de onde vem o que ele solta, pra quem ainda não o venceu: o lugar ou o jeito dele, nunca o nome (ver Origem)
const ESPECIES := {
	"coelho": {"pista": "De quem mora no capim e some aos pulos antes de você chegar perto", "raros": {"semente_milho": .06, "pe_de_coelho": .02}, "arisco": true, "passeio": 1.45, "corrida": 4.2, "carne": 1, "pele": 1, "caixa": Vector3(.45, .6, .65), "pulo": .14},
	"cervo": {"pista": "De quem carrega galhos na cabeça, e dispara ao menor barulho", "raros": {"muda_mata": .08}, "arisco": true, "passeio": 1.45, "corrida": 5.3, "carne": 2, "pele": 2, "caixa": Vector3(.8, 1.8, 1.4), "pulo": .05},
	"javali": {"pista": "De quem fuça o chão do mato, e abaixa a cabeça antes de vir", "raros": {"remedio": .06}, "arisco": false, "passeio": 1.15, "corrida": 3.7, "carne": 1, "pele": 1, "caixa": Vector3(.8, 1.05, 1.4), "pulo": .03, "firme": true,
		"olho": {"ve": 9.0, "abre": 170.0, "ouve": 4.0, "tolera": 4.0, "pavio": 1.5, "larga": 11.0, "persegue": 14.0, "cansa": 12.0, "procura": 2.0, "insiste": 0.0, "som": "ronca"},
		"golpe": {"dano": 10.0, "de": 2.2, "avisa": .8, "bate": .2, "descansa": 1.0, "folga": .3, "alcance": 2.4, "arco": 110.0, "avanca": .9, "jeito": "chifrada", "som": "bufa"}},
	"lobo": {"pista": "De quem canta pra lua, e nunca anda sozinho", "raros": {"casaco": .03, "colar_de_presas": .04}, "arisco": false, "passeio": 1.6, "corrida": 4.6, "carne": 1, "pele": 2, "caixa": Vector3(.6, 1.15, 1.5), "pulo": .05,
		"olho": {"ve": 12.0, "abre": 200.0, "ouve": 5.0, "tolera": 5.5, "pavio": 1.5, "larga": 22.0, "persegue": 45.0, "cansa": 40.0, "procura": 7.0, "insiste": 0.0, "cacador": true, "som": "ameaca",
			"de_noite": {"ve": 14.0, "tolera": 8.0, "pavio": 1.1, "insiste": 5.0}},
		"golpe": {"dano": 9.0, "de": 2.6, "avisa": .65, "bate": .18, "descansa": .6, "folga": .6, "alcance": 2.7, "largura": 1.0, "avanca": 1.9, "jeito": "bote", "som": "rosna"}},
	# coleira = m de casa em que larga a briga; cura_s = s pra sarar inteiro
	# corpo = largura e altura do que bate em parede; pesado = não é empurrado; chefe = o nome na BarraDeLuta; golpes, sequencia, furia e coleira: ver Ogro
	"ogro": {"ritmo": {}, "pista": "De quem acendeu aquela fumaça lá no alto da serra", "raros": {"espada_ferro": .05}, "chefe": "Ogro da serra", "arisco": false, "passeio": 1.3, "corrida": 3.3, "carne": 4, "pele": 3, "solta": {"couro_ogro": 4, "muda_pinheiro": 1}, "caixa": Vector3(1.9, 3.0, 1.6), "corpo": Vector2(1.3, 2.9), "pulo": 0.0, "firme": true, "pesado": true,
		"olho": {"ve": 15.0, "abre": 200.0, "ouve": 6.0, "alto": 2.3, "tolera": 9.0, "pavio": 2.0, "larga": 24.0, "persegue": 30.0, "cansa": 30.0, "procura": 5.0, "insiste": 0.0, "som": "resmunga"},
		"golpes": {
			"porretada": {"esmaga": true, "dano": 34.0, "de": 3.1, "avisa": 1.15, "trava": .32, "bate": .2, "descansa": 1.9, "folga": .3, "raio": 1.5, "longe": 2.5, "altura": 3.5, "vem": 2.4, "jeito": "porretada", "som": "ergue", "dor": "golpe_bicho"},
			"varrida": {"dano": 24.0, "de": 3.3, "avisa": 1.0, "trava": .25, "bate": .3, "descansa": 1.1, "folga": .4, "alcance": 4.1, "miolo": 1.55, "arco": 230.0, "altura": 2.2, "vem": 1.2, "jeito": "varrida", "som": "gira", "dor": "golpe_bicho"},
			"investida": {"dano": 20.0, "de": 11.0, "perto": 5.5, "a_cada": 8.0, "avisa": .95, "trava": .25, "bate": .6, "descansa": 1.3, "folga": .3, "alcance": 7.4, "largura": 2.0, "altura": 2.6, "vem": 1.2, "avanca": 6.4, "jeito": "investida", "som": "dispara", "dor": "golpe_bicho"}},
		"sequencia": ["porretada", "porretada", "varrida"],
		"furia": {"abaixo": .5, "avisa": .75, "descansa": .8, "corrida": 4.0},
		"coleira": 22.0, "cura_s": 25.0},
	# o chefe da mina, num carrinho: ver ReiDaMina. A vida e o ponto fraco dele estão em data/masmorras.json
	"rei_da_mina": {"ritmo": {"segura": ["picaretada", "disparada"], "combo": [2, 3], "sozinho": ["volta"]}, "pista": "De quem dá as ordens debaixo da terra sem descer do carrinho", "chefe": "Rei da mina", "arisco": false, "passeio": 1.2, "corrida": 3.6, "carne": 0, "pele": 0, "caixa": Vector3(1.9, 2.9, 2.4), "corpo": Vector2(1.5, 2.6), "pulo": 0.0, "firme": true, "pesado": true,
		"olho": {"ve": 30.0, "abre": 300.0, "ouve": 12.0, "alto": 2.3, "tolera": 12.0, "pavio": 1.0, "larga": 60.0, "persegue": 60.0, "cansa": 9999.0, "procura": 5.0, "insiste": 1.0, "som": "rei_ri"},
		"golpes": {
			"picaretada": {"dano": 26.0, "de": 3.3, "avisa": .95, "trava": .28, "bate": .2, "descansa": 1.0, "folga": .35, "raio": 1.45, "longe": 2.6, "altura": 3.0, "vem": 2.0, "jeito": "picaretada", "som": "ergue", "dor": "golpe_bicho"},
			"disparada": {"esmaga": true, "dano": 24.0, "de": 40.0, "avisa": 1.15, "trava": .3, "bate": 1.55, "descansa": 1.0, "folga": .4, "alcance": 18.0, "largura": 2.0, "altura": 2.4, "avanca": 18.0, "atropela": 1.1, "jeito": "disparada", "som": "rei_apita", "dor": "golpe_bicho"},
			"dinamite": {"mal": "fogo", "chamas": 1.25, "dano": 22.0, "de": 40.0, "avisa": .75, "bate": 1.75, "descansa": 1.0, "folga": .4, "raio": 2.3, "longe": 0.0, "altura": 2.4, "joga": true, "jeito": "dinamite", "som": "rei_ri", "dor": "golpe_bicho"},
			"volta": {"esmaga": true, "dano": 28.0, "de": 40.0, "avisa": 1.5, "trava": .3, "bate": 4.0, "descansa": 1.2, "folga": .5, "altura": 2.4, "avanca": 0.0, "atropela": 1.15, "jeito": "disparada", "som": "rei_apita", "dor": "golpe_bicho"}},
		"sequencia": ["disparada", "picaretada", "dinamite"],
		"furia": {"abaixo": .5, "avisa": .85, "descansa": .9, "corrida": 4.3, "sequencia": ["volta", "disparada", "picaretada", "dinamite"]}},
	# o chefe da geleira: ver Dragao. O que derruba ele é o teto; a vida e o ponto fraco estão em data/masmorras.json
	"dragao": {"ritmo": {"segura": ["sopro", "mordida", "rabada"], "combo": [2, 3], "sozinho": ["voo"]}, "pista": "De quem dorme atrás de muito gelo, com o peito quente", "chefe": "Dragão da geleira", "arisco": false, "passeio": 1.4, "corrida": 3.4, "carne": 0, "pele": 0, "caixa": Vector3(2.6, 4.7, 3.4), "corpo": Vector2(2.2, 3.2), "pulo": 0.0, "firme": true, "pesado": true,
		"olho": {"ve": 30.0, "abre": 300.0, "ouve": 12.0, "alto": 3.6, "tolera": 13.0, "pavio": 1.2, "larga": 60.0, "persegue": 60.0, "cansa": 9999.0, "procura": 5.0, "insiste": 1.0, "som": "dragao_rosna"},
		"golpes": {
			"sopro": {"mal": "fogo", "chamas": 1.2, "dano": 27.0, "de": 40.0, "avisa": 1.3, "trava": .4, "bate": 1.25, "descansa": .85, "folga": .3, "alcance": 17.0, "largura": 2.4, "altura": 4.0, "vem": 1.3, "jeito": "sopro", "som": "dragao_puxa", "dor": "golpe_bicho"},
			"mordida": {"dano": 30.0, "de": 5.0, "avisa": 1.0, "trava": .3, "bate": .22, "descansa": .7, "folga": .25, "raio": 1.6, "longe": 3.7, "altura": 3.5, "vem": 2.2, "jeito": "mordida", "som": "dragao_rosna", "dor": "golpe_bicho"},
			"rabada": {"mal": "gelo", "dano": 24.0, "de": 4.8, "avisa": 1.08, "trava": .25, "bate": .5, "descansa": .75, "folga": .3, "alcance": 5.6, "miolo": .4, "arco": 360.0, "altura": 1.9, "vem": 1.0, "jeito": "rabada", "som": "gira", "dor": "golpe_bicho"},
			"cospe": {"mal": "fogo", "chamas": 1.3, "dano": 20.0, "de": 40.0, "avisa": 1.1, "trava": .4, "bate": .6, "descansa": .3, "folga": .25, "raio": 2.1, "longe": 0.0, "alcance": 14.0, "largura": 1.6, "altura": 9.0, "vem": .3, "jeito": "cospe", "som": "dragao_puxa", "dor": "golpe_bicho"},
			"pouso": {"esmaga": true, "dano": 34.0, "de": 40.0, "avisa": 1.5, "trava": .45, "bate": .5, "descansa": 1.6, "folga": .6, "raio": 2.7, "longe": 0.0, "altura": 6.0, "vem": .5, "jeito": "pouso", "som": "dragao_asas", "dor": "golpe_bicho"}},
		"sequencia": ["sopro", "mordida", "sopro", "rabada"],
		"furia": {"abaixo": .5, "avisa": .95, "descansa": 1.0, "corrida": 4.0, "sequencia": ["voo", "sopro", "rabada", "sopro", "mordida"]}},
	# a chefe da árvore oca: ver Rainha. O que derruba ela são os cabos da teia; a vida e o ponto fraco estão em data/masmorras.json
	"aranha_rainha": {"ritmo": {"segura": ["mergulho", "bote", "varrida"], "combo": [2, 3]}, "pista": "De quem borda o escuro, dentro do maior tronco da ilha grande", "chefe": "Aranha-rainha", "arisco": false, "passeio": 1.4, "corrida": 3.7, "carne": 0, "pele": 0, "caixa": Vector3(2.5, 2.4, 3.3), "corpo": Vector2(1.9, 1.8), "pulo": 0.0, "firme": true, "pesado": true,
		"olho": {"ve": 30.0, "abre": 360.0, "ouve": 12.0, "alto": 1.4, "tolera": 13.0, "pavio": 1.0, "larga": 60.0, "persegue": 60.0, "cansa": 9999.0, "procura": 5.0, "insiste": 1.0, "som": "chia"},
		"golpes": {
			"mergulho": {"esmaga": true, "dano": 30.0, "de": 40.0, "avisa": 1.25, "trava": .4, "bate": .5, "descansa": 1.1, "folga": .5, "raio": 2.0, "longe": 0.0, "altura": 6.0, "vem": .3, "jeito": "mergulho", "som": "rainha_chia", "dor": "golpe_bicho"},
			"cuspe": {"dano": 12.0, "de": 40.0, "avisa": .95, "trava": .35, "bate": .45, "descansa": .4, "folga": .6, "raio": 1.5, "longe": 0.0, "altura": 12.0, "vem": .3, "jeito": "cuspe", "som": "chia", "dor": "estala"},
			"bote": {"dano": 25.0, "de": 9.0, "avisa": .95, "trava": .3, "bate": .45, "descansa": 1.1, "folga": .5, "raio": 1.7, "longe": 0.0, "altura": 3.0, "vem": .3, "jeito": "bote", "som": "rainha_chia", "dor": "golpe_bicho"},
			"varrida": {"dano": 21.0, "de": 4.0, "avisa": .95, "trava": .25, "bate": .36, "descansa": 1.1, "folga": .5, "alcance": 4.3, "arco": 200.0, "altura": 1.9, "vem": .7, "jeito": "varrida", "som": "chia", "dor": "golpe_bicho"}},
		"sequencia": ["cuspe", "mergulho"],
		"furia": {"abaixo": .5, "avisa": .85, "descansa": .9, "corrida": 4.3, "sequencia": ["cuspe", "cuspe", "mergulho"]}},
	# a que sai dos casulos da rainha: uma aranha pequena, de um golpe só
	"aranhinha": {"de": "aranha", "tamanho": .58, "vida": 1.0, "arisco": false, "passeio": 1.8, "corrida": 4.0, "carne": 0, "pele": 0, "caixa": Vector3(.7, .6, .7), "corpo": Vector2(.5, .5), "pulo": 0.0,
		"olho": {"ve": 30.0, "abre": 360.0, "ouve": 8.0, "alto": .4, "tolera": 9.0, "pavio": .5, "larga": 60.0, "persegue": 60.0, "cansa": 9999.0, "procura": 3.0, "insiste": 3.0, "som": "chia"},
		"golpes": {
			"bote": {"dano": 4.0, "de": 2.1, "avisa": .75, "bate": .2, "descansa": .7, "folga": 1.0, "alcance": 2.2, "largura": .8, "avanca": 1.4, "jeito": "bote", "som": "chia"}}},
	# sorteia = solta uma destas, e só; golpes = um por arma: ver Goblin; grita = flechado, chama o bando (os outros vêm sozinhos); de_longe = o golpe em quem está onde ele não chega
	"goblin": {"pista": "De quem ri no escuro da caverna, em bando, sentado no minério", "raros": {"lingote_cobre": .08, "cristal": .03, "luva_de_arqueiro": .03}, "grita": true, "de_longe": {"dano": 5.0, "de": 15.0, "avisa": .9, "bate": .3, "descansa": .7, "folga": 1.6, "alcance": 17.0, "largura": .5, "altura": 9.0, "vem": 1.0, "jeito": "paulada", "som": "atica", "dor": "golpe_pedra"}, "arisco": false, "passeio": 1.5, "corrida": 4.7, "carne": 0, "pele": 0, "sorteia": ["carvao_pedra", "carvao_pedra", "cobre", "tocha", "cipo"], "caixa": Vector3(.75, 1.25, .75), "corpo": Vector2(.5, 1.15), "pulo": 0.0,
		"olho": {"ve": 12.0, "abre": 210.0, "ouve": 5.0, "tolera": 6.0, "pavio": 1.3, "larga": 18.0, "persegue": 26.0, "cansa": 25.0, "procura": 5.0, "insiste": 4.0, "cacador": true, "som": "risada"},
		"golpes": {
			"faca": {"dano": 6.0, "de": 3.3, "avisa": .6, "bate": .2, "descansa": .5, "folga": 1.3, "alcance": 3.2, "largura": .9, "avanca": 2.3, "jeito": "facada", "som": "atica", "dor": "lamina"},
			"porrete": {"dano": 9.0, "de": 2.1, "avisa": .85, "bate": .18, "descansa": .85, "folga": 1.5, "alcance": 2.2, "arco": 110.0, "avanca": .7, "jeito": "paulada", "som": "atica", "dor": "golpe_bicho"}}},
	# a queda é da copa: `longe` muda a cada vez; ver Aranha
	"aranha": {"pista": "De quem espera na copa das árvores, pendurado num fio", "raros": {"arco": .05, "garra_de_escalada": .05}, "arisco": false, "passeio": 1.6, "corrida": 4.4, "carne": 0, "pele": 0, "solta": {"teia": 2}, "caixa": Vector3(.95, .85, 1.0), "corpo": Vector2(.7, .8), "pulo": 0.0,
		"olho": {"ve": 10.0, "abre": 240.0, "ouve": 5.0, "alto": .6, "tolera": 5.0, "pavio": 1.3, "larga": 13.0, "persegue": 15.0, "cansa": 16.0, "procura": 3.0, "insiste": 3.0, "som": "chia"},
		"golpes": {
			"queda": {"mal": "veneno", "dano": 8.0, "de": 0.0, "avisa": 1.3, "trava": .4, "bate": .32, "descansa": 1.1, "folga": .8, "raio": 1.1, "longe": 0.0, "altura": 6.0, "vem": .2, "jeito": "queda", "som": "chia"},
			"bote": {"mal": "veneno", "dano": 7.0, "de": 2.5, "avisa": .65, "bate": .2, "descansa": .6, "folga": .5, "alcance": 2.6, "largura": .9, "avanca": 1.7, "jeito": "bote", "som": "chia"}}},
	"sapo": {"pista": "De quem boia no pântano só com os olhos de fora", "raros": {"curativo": .10, "cristal": .03, "nadadeira": .08}, "arisco": false, "passeio": 1.6, "corrida": 3.4, "carne": 1, "pele": 0, "solta": {"gosma": 1}, "caixa": Vector3(1.25, 1.25, 1.3), "corpo": Vector2(.9, 1.2), "pulo": 0.0,
		"olho": {"ve": 11.0, "abre": 280.0, "ouve": 6.0, "alto": 1.0, "tolera": 6.5, "pavio": 1.4, "larga": 15.0, "persegue": 14.0, "cansa": 18.0, "procura": 3.0, "insiste": 3.5, "som": "coaxa"},
		"golpes": {
			"lingua": {"mal": "veneno", "dano": 6.0, "de": 7.5, "avisa": 1.0, "trava": .35, "bate": .26, "descansa": .85, "folga": 1.2, "alcance": 8.0, "largura": .5, "altura": 6.5, "vem": .8, "jeito": "lingua", "som": "incha", "dor": "estala"},
			"barrigada": {"dano": 10.0, "de": 2.6, "avisa": .95, "trava": .3, "bate": .34, "descansa": 1.0, "folga": .7, "raio": 1.3, "longe": 1.35, "altura": 2.0, "vem": .8, "avanca": 1.2, "jeito": "barrigada", "som": "incha", "dor": "golpe_bicho"}}},
	# fraco por carne no chão: ver Raposa
	"raposa": {"pista": "De quem rouba a carne que você largou no chão", "raros": {"chapeu_de_pena": .04, "lingote_cobre": .06, "cristal": .02}, "arisco": true, "passeio": 1.5, "corrida": 5.6, "carne": 0, "pele": 2, "caixa": Vector3(.5, .75, 1.05), "pulo": .05},
	# a marrada joga longe: ver Cabra
	"cabra": {"pista": "De quem raspa o casco na pedra da serra quando chega visita", "raros": {"garra_de_escalada": .04, "lingote_ferro": .05, "cristal": .02}, "arisco": false, "passeio": 1.2, "corrida": 4.0, "carne": 2, "pele": 1, "caixa": Vector3(.75, 1.25, 1.3), "pulo": .05, "firme": true,
		"olho": {"ve": 9.0, "abre": 260.0, "ouve": 4.0, "tolera": 4.2, "pavio": 1.7, "larga": 12.0, "persegue": 13.0, "cansa": 12.0, "procura": 2.0, "insiste": 0.0, "som": "cabra"},
		"golpe": {"dano": 8.0, "de": 4.4, "avisa": 1.1, "trava": .25, "bate": .40, "descansa": 1.1, "folga": 1.1, "alcance": 4.6, "largura": 1.1, "avanca": 3.8, "jeito": "marrada", "som": "cabra_raspa", "dor": "golpe_bicho"}},
	# o baú que não é baú: ver Mimico. Solta o que um baú teria
	"mimico": {"pista": "De um baú de caverna que range antes de alguém abrir", "nome": "Mímico", "raros": {"ima_de_cobre": .10, "cristal": .10}, "arisco": false, "passeio": 1.2, "corrida": 3.1, "carne": 0, "pele": 0, "solta": {"lingote_cobre": 2, "tocha": 3}, "sorteia": ["bronze", "lingote_ferro", "remedio", "flecha_cobre"], "caixa": Vector3(.95, .8, .8), "corpo": Vector2(.8, .75), "pulo": 0.0, "firme": true,
		"olho": {"ve": 9.0, "abre": 300.0, "ouve": 5.0, "alto": .6, "tolera": 6.0, "pavio": .8, "larga": 11.0, "persegue": 11.0, "cansa": 14.0, "procura": 3.0, "insiste": 2.0, "som": "mimico_range"},
		"golpe": {"dano": 10.0, "de": 2.4, "avisa": .85, "trava": .22, "bate": .30, "descansa": 1.0, "folga": .6, "alcance": 2.6, "largura": 1.1, "avanca": 1.7, "jeito": "dentada", "som": "mimico_abre", "dor": "mordida"}},
	# vira = em quantos de quem ele se divide: ver Slime. sorteia = o que ele tinha engolido
	"slime": {"pista": "De quem anda quicando pelo campo, com o almoço à mostra na barriga", "raros": {"bota_de_mola": .04, "lingote_cobre": .08, "cristal": .02}, "vira": {"slimezinho": 2}, "arisco": false, "passeio": .95, "corrida": 2.3, "carne": 0, "pele": 0, "sorteia": ["graveto", "graveto", "pedra", "cipo", "carvao_pedra"], "caixa": Vector3(1.05, .85, 1.05), "corpo": Vector2(.8, .8), "pulo": 0.0,
		"olho": {"ve": 8.0, "abre": 200.0, "ouve": 4.0, "alto": .5, "tolera": 3.8, "pavio": 1.5, "larga": 11.0, "persegue": 12.0, "cansa": 14.0, "procura": 2.0, "insiste": 0.0, "som": "borbulha"},
		"golpe": {"dano": 7.0, "de": 2.5, "avisa": .85, "trava": .22, "bate": .36, "descansa": .95, "folga": .8, "alcance": 2.7, "largura": 1.0, "altura": 1.6, "avanca": 1.9, "jeito": "esborracha", "som": "gosma_aperta", "dor": "ploft"}},
	"slimezinho": {"pista": "De cada metade que sobra quando o que quica no campo se parte", "de": "slime", "tamanho": .58, "vida": 5.0, "arisco": false, "passeio": 1.0, "corrida": 2.6, "carne": 0, "pele": 0, "sorteia": ["gosma", "gosma", "graveto"], "caixa": Vector3(.65, .55, .65), "corpo": Vector2(.5, .48), "pulo": 0.0,
		"olho": {"ve": 8.0, "abre": 200.0, "ouve": 4.0, "alto": .3, "tolera": 3.0, "pavio": 1.5, "larga": 9.0, "persegue": 10.0, "cansa": 12.0, "procura": 2.0, "insiste": 0.0, "som": "borbulha"},
		"golpe": {"dano": 4.0, "de": 2.0, "avisa": .75, "trava": .2, "bate": .3, "descansa": .8, "folga": 1.0, "alcance": 2.1, "largura": .8, "altura": 1.3, "avanca": 1.5, "jeito": "esborracha", "som": "gosma_aperta", "dor": "ploft"}},
	# mini chefe: ver SlimeRei. pula = [menos, mais] m que o pulão alcança; so_dele = sai na primeira vitória, e `depois` é a chance nas outras
	"slime_rei": {"pista": "De quem juntou as poças roxas num canto do campo, e usa coroa", "chefe": "Slime rei", "nome": "Slime rei", "raros": {"espada_ferro": .08}, "tamanho": [1.75, 3.0], "perde": .2, "so_dele": "trampolim", "depois": .35, "arisco": false, "passeio": 1.1, "corrida": 3.0, "carne": 0, "pele": 0, "solta": {"gosma": 5, "lingote_cobre": 3}, "caixa": Vector3(3.0, 2.3, 3.0), "corpo": Vector2(1.9, 1.9), "pulo": 0.0, "firme": true, "pesado": true,
		"olho": {"ve": 13.0, "abre": 220.0, "ouve": 5.0, "alto": 1.4, "tolera": 7.5, "pavio": 2.0, "larga": 22.0, "persegue": 26.0, "cansa": 30.0, "procura": 4.0, "insiste": 0.0, "som": "slime_rei_ronca"},
		"golpes": {
			"pulao": {"esmaga": true, "dano": 24.0, "de": 9.5, "pula": [2.2, 9.0], "avisa": 1.2, "trava": .38, "bate": .72, "descansa": 1.9, "folga": .35, "raio": 1.9, "longe": 9.0, "altura": 3.0, "vem": .8, "jeito": "pulao", "som": "slime_rei_aperta", "dor": "golpe_bicho"},
			"empurrao": {"dano": 16.0, "de": 4.4, "avisa": .95, "trava": .25, "bate": .42, "descansa": 1.2, "folga": .4, "alcance": 5.2, "largura": 2.0, "altura": 2.0, "vem": .8, "avanca": 3.4, "jeito": "esborracha", "som": "slime_rei_aperta", "dor": "golpe_bicho"}},
		"sequencia": ["pulao", "pulao", "empurrao"],
		"furia": {"abaixo": .45, "avisa": .8, "descansa": .85, "sequencia": ["pulao", "empurrao", "pulao"]},
		"coleira": 24.0, "cura_s": 22.0},
	# mini chefe que não morre: ver Cavaleiro. De frente, só com a guarda aberta
	"cavaleiro": {"pista": "De um velho na fogueira, perto de uma ruína, que só quer uma boa luta", "chefe": "Cavaleiro esquecido", "nome": "Cavaleiro esquecido", "raros": {"espada_ferro": .10}, "so_dele": "escudo_do_cavaleiro", "depois": .0, "arisco": false, "passeio": 1.3, "corrida": 2.7, "carne": 0, "pele": 0, "solta": {"lingote_ferro": 2, "curativo": 1}, "caixa": Vector3(.95, 1.95, .95), "corpo": Vector2(.6, 1.85), "pulo": 0.0, "firme": true, "pesado": true,
		"olho": {"ve": 11.0, "abre": 230.0, "ouve": 4.0, "alto": 1.6, "tolera": 4.0, "pavio": 2.6, "larga": 20.0, "persegue": 20.0, "cansa": 30.0, "procura": 3.0, "insiste": 0.0, "som": "cavaleiro_chama"},
		"golpes": {
			"corte": {"dano": 15.0, "de": 2.7, "avisa": .90, "trava": .24, "bate": .28, "descansa": 1.5, "folga": .55, "alcance": 3.1, "arco": 130.0, "altura": 1.9, "vem": 1.1, "avanca": .8, "jeito": "corte", "som": "cavaleiro_ergue", "dor": "lamina"},
			"trombada": {"dano": 19.0, "de": 5.6, "avisa": 1.10, "trava": .32, "bate": .50, "descansa": 1.9, "folga": .55, "alcance": 6.0, "largura": 1.2, "altura": 1.9, "vem": 1.1, "avanca": 5.0, "jeito": "trombada", "som": "cavaleiro_ombro", "dor": "segura_ferro"}},
		"sequencia": ["corte", "trombada", "corte"],
		"furia": {"abaixo": .4, "avisa": .85, "sequencia": ["trombada", "corte", "corte"]},
		"coleira": 20.0, "cura_s": 20.0},
	# voa: ver Morcego
	"morcego": {"pista": "De quem dorme de cabeça pra baixo no teto da caverna", "raros": {"cristal": .04, "capa_de_morcego": .04}, "arisco": false, "passeio": 2.2, "corrida": 5.2, "carne": 0, "pele": 0, "solta": {"adubo": 1}, "caixa": Vector3(.95, .8, .95), "corpo": Vector2(.6, .55), "pulo": 0.0,
		"olho": {"ve": 13.0, "abre": 360.0, "ouve": 3.0, "alto": .3, "tolera": 7.0, "pavio": 1.2, "larga": 17.0, "persegue": 26.0, "cansa": 18.0, "procura": 4.0, "insiste": 2.4, "som": "guincha"},
		"golpe": {"dano": 5.0, "de": 3.5, "avisa": .85, "trava": .3, "bate": .32, "descansa": 1.15, "folga": 1.1, "alcance": 3.9, "largura": .8, "altura": 2.6, "vem": .25, "avanca": 3.4, "jeito": "mergulho", "som": "guincha", "dor": "mordida"}},
	# casca = quanto cada ferramenta machuca, pelo id ou pelo `tool` dela; resto = tudo o mais: ver Golem
	"golem": {"pista": "Do peito de quem se finge de pedra, no fundo da caverna", "raros": {"cristal": .12}, "casca": {"pick": 4.0, "malho_da_mina": 1.0, "resto": .16}, "arisco": false, "passeio": 1.5, "corrida": 1.9, "carne": 0, "pele": 0, "solta": {"pedra": 4, "coracao_golem": 1}, "caixa": Vector3(1.4, 1.6, 1.2), "corpo": Vector2(.96, 1.5), "pulo": 0.0, "firme": true, "pesado": true,
		"olho": {"ve": 14.0, "abre": 300.0, "ouve": 7.0, "alto": 1.3, "tolera": 8.0, "pavio": .8, "larga": 17.0, "persegue": 20.0, "cansa": 25.0, "procura": 4.0, "insiste": 1.5, "som": "raspa"},
		"golpes": {
			"soco": {"dano": 22.0, "de": 2.5, "avisa": 1.25, "trava": .35, "bate": .22, "descansa": 2.2, "folga": .5, "raio": 1.35, "longe": 1.65, "altura": 2.2, "vem": 1.2, "jeito": "soco", "som": "raspa", "dor": "golpe_bicho"},
			"pedrada": {"dano": 14.0, "de": 14.0, "avisa": 1.35, "trava": .4, "bate": .5, "descansa": 1.2, "folga": .6, "raio": 1.1, "longe": 6.0, "altura": 9.0, "vem": 1.5, "jeito": "pedrada", "som": "raspa", "dor": "golpe_pedra"}}},
}

var especie: String
var vida := 1.0
var estado := Estado.PASTA
var corpo := CorpoVoxel.new()
var bando := 0
var lider := false
var casa := Vector3.INF     # onde mora: passeia até `quintal` metros dela. INF = anda por aí
var quintal := 12.0
var cerca := AABB()         # não sai daqui de dentro, nem empurrado; sem tamanho = anda solto. Quem mora em dungeon tem a sala, e quem cuida dele é ela
var curral := Callable()    # (ponto, folga em m) -> bool: na sala que não é quadrada, a `cerca` é só a caixa em volta, e isto diz o que é dela mesmo
var jeito := ""             # o que faz calmo, e a pose disso: uma do corpo dele, ou nada
var foge_de := Vector3.ZERO
var fauna: Fauna
var cochila := false        # mini chefe solto no mundo: longe, fora da tela e em paz, para até alguém chegar ou olhar. Quem liga é o Redutos e o Covil
var _cochilo := false
var _cochilo_em := 0.0
var _destino := Vector3.ZERO
var _pensa_em := 0.0
var _brabo := 0.0
var ataque := Ataque.new(self)
var ponto: PontoFraco    # só o chefe de dungeon tem: fora dele, golpe nenhum tira vida
var ritmo: Ritmo         # só o chefe que não se decora tem
var _encolhe := 0.0      # 1 = segurando o golpe no alto
var _marca: MarcaDeGolpe
var _tontura: Tontura
var _olhos: OlhosNoEscuro
var atencao: Atencao     # null em quem só foge
var _avanca := false     # é a vez dele de bater
var _dispara := 0.0
var _alvejado := 0.0
var _beira := Vector3.ZERO  # pra que lado é a terra, de quem caiu na água
var _beira_em := 0.0
var _boiando := false
var _tentando := 0.0     # s sem conseguir chegar em quem atira nele
var _some := 0.0         # s que ainda corre pra longe
var _nao_chega := 0.0    # s que ainda lembra que lá não dá pra ir
var _barrado := false    # neste passo, alguma coisa além da parede segurou ele (o fogo, no lobo)
var enrolado := 0.0      # s que ainda fica preso na teia do Arco da rainha
var _sem_teia := 0.0
var _enrola: MeshInstance3D
var dourado: Dourado     # null em quem é da cor de sempre
var _empurrao := 0.0
var _empurra_de := Vector3.ZERO
var _desvio := 0.0       # segundos contornando o que está na frente
var _lado := 1.0
var _encara := Vector3.ZERO  # rodeando, olha pra pessoa e não pra onde anda
var _de := Vector3.ZERO
var _modelo := Node3D.new()
var _partes: Dictionary = {}
var _vivo: CorpoVivo    # null em quem é de peças
var _deve := 0.0         # s sem fazer a pose
var _pose_em := Vector3.INF  # onde estava na última
var _colunas := {}       # célula -> altura do chão, guardada por um instante
var _colunas_ate := 0.0
var _passo := 0.0
var _ritmo := 0.0        # 0 = parado, 1 = correndo
var _treme := 0.0
var _trava := 0.0        # parado junto com a arma que acertou
var _pisca := 0.0
var _inclina := 0.0      # 1 = acabou de apanhar
var _forca := 1.0
var _calado := false     # flechado, sem chamar o bando
static var _branco: TintaLisa
static var _chefes: Dictionary = {}

func dados() -> Dictionary:
	return linha(especie)

# A linha de uma espécie. O chefe de dungeon, `chefe_<id dela>`, é a de um bicho daqui com o que está em `chefe`, em data/masmorras.json, por cima.
static func linha(qual: String) -> Dictionary:
	if ESPECIES.has(qual):
		return ESPECIES[qual]
	if not _chefes.has(qual):
		var dele: Dictionary = Dados.masmorra(qual.trim_prefix("chefe_"))["chefe"]
		var base: Dictionary = ESPECIES[dele["de"]].duplicate(true)
		base.erase("raros")  # chefe de dungeon tem o baú dele
		for campo: String in dele:
			if campo in ["golpes", "furia"]:
				for nome: String in dele[campo]:
					base[campo][nome] = base[campo][nome].merged(dele[campo][nome], true) if dele[campo][nome] is Dictionary else dele[campo][nome]
			else:
				base[campo] = dele[campo]
		var onde: Array = dele["ponto"]["onde"]
		base["ponto"] = dele["ponto"].merged({"onde": Vector3(onde[0], onde[1], onde[2])}, true)
		_chefes[qual] = base
	return _chefes[qual]

# De que bicho são o corpo, o som e as lascas.
func modelo() -> String:
	return dados().get("de", especie)

func vida_cheia() -> float:
	return dados()["vida"] if dados().has("vida") else Dados.const_("animais_vida")[especie]

func configurar(nova: String, onde: Vector3, da_fauna: Fauna, mundo: Mundo) -> void:
	especie = nova
	fauna = da_fauna
	vida = vida_cheia()
	var caixa_dele: Vector3 = dados()["caixa"]
	corpo.mundo = mundo
	var inteiro: Vector2 = dados().get("corpo", Vector2(minf(caixa_dele.x, 0.8), minf(caixa_dele.y, 1.8)))
	corpo.largura = inteiro.x
	corpo.altura = inteiro.y
	corpo.position = onde
	corpo.top_level = true
	add_child(corpo)
	add_child(_modelo)
	_montar_modelo()
	if dados().has("ponto"):
		ponto = PontoFraco.de(self)
		var parte: String = dados()["ponto"]["parte"]
		ponto.montar(_junta(parte), _pivo(parte))
	if dados().has("golpe") or dados().has("golpes"):
		_marca = MarcaDeGolpe.new(caixa_dele.y)
		if caixa_dele.y > 2.0 or dados().has("golpes"):  # nestes é a pose que se lê de longe
			_marca.maximo = 1.8
		add_child(_marca)
		_tontura = Tontura.new(caixa_dele.y)
		add_child(_tontura)
	if dados().has("ritmo"):
		ritmo = Ritmo.new(dados()["ritmo"], hash([fauna.sorte.state, especie]))
	if especie == "lobo":
		_olhos = OlhosNoEscuro.new()
		_junta("cabeca").add_child(_olhos)
	if dados().has("olho"):
		atencao = Atencao.new(self)
		atencao._olha_em = fauna.sorte.randf() * Atencao.OLHA_A_CADA  # cada um olha num quadro
	_de = onde
	position = onde
	_modelo.rotation.y = fauna.sorte.randf() * TAU
	_pensa_em = fauna.sorte.randf() * 2.0

func _montar_modelo() -> void:
	_vivo = _corpo_de(modelo())
	_vivo.montar(_modelo)
	_vivo.sorte.seed = get_instance_id()  # e não o da fauna: o sorteio dela não pode mudar por causa do desenho
	_partes = {"pele": _vivo.corpo.pele}

# O chefe de pele inteira que não é Quadrupede diz qual é o esqueleto dele: é nele que a flecha crava. null = peças, ou `_vivo`.
func pele_dobrada() -> Esqueleto:
	return null

# A peça do corpo em que se prende alguma coisa, e onde ela nasce.
func _junta(parte: String) -> Node3D:
	return _partes[parte] if _vivo == null else _vivo.prender(parte)

func _pivo(parte: String) -> Vector3:
	return Modelos.partes(modelo())[parte]["pivo"] if _vivo == null else _vivo.corpo.casa(parte)

func _por_parte(nome: String, pai: Node3D, pivo_do_pai := Vector3.ZERO) -> MeshInstance3D:
	var peca: Dictionary = Modelos.partes(modelo())[nome]
	var m := MeshInstance3D.new()
	m.mesh = peca["malha"]
	m.position = peca["pivo"] - pivo_do_pai
	pai.add_child(m)
	_partes[nome] = m
	return m

func caixa() -> AABB:
	var t: Vector3 = dados()["caixa"]
	var lado := maxf(t.x, t.z * 0.75)  # ele gira; a caixa não
	return AABB(corpo.position - Vector3(lado / 2, 0, lado / 2), Vector3(lado, t.y, lado))

# Enrolado em teia por tantos s: não anda, não bate, e quem voava cai. Chefe rasga na hora. false = não pegou.
func enrolar(s: float) -> bool:
	if vida <= 0 or dados().has("chefe") or enrolado > 0 or _sem_teia > 0:
		return false
	enrolado = s
	if ataque.ativo():
		ataque.largar()
	_avanca = false
	Sons.tocar("teia_gruda", corpo.position)
	if is_inside_tree():
		_enrola = MeshInstance3D.new()
		_enrola.mesh = Mata.enrolado()
		var t: Vector3 = dados()["caixa"]
		_enrola.scale = Vector3(t.x * 0.62, t.y * 0.5, t.z * 0.62)
		_enrola.position.y = t.y * 0.5
		_modelo.add_child(_enrola)
	return true

# Chamar antes de tudo, em quem tem o seu passo. true = está preso, e o passo acabou.
func _na_teia(dt: float) -> bool:
	_sem_teia -= dt
	if enrolado <= 0:
		return false
	enrolado -= dt
	_ritmo = 0.0
	_de = corpo.position
	corpo.mover(Vector3.ZERO, dt)
	if enrolado <= 0:
		_sem_teia = SOLTO_S
		if _enrola != null:
			_enrola.queue_free()
			_enrola = null
			Lascas.do_objeto(get_parent(), "casulo", corpo.position + Vector3.UP * dados()["caixa"].y * 0.6, Vector3.UP, true)
	return true

func cochilando() -> bool:
	return _cochilo

func _cochilar(dt: float) -> bool:
	_cochilo_em -= dt
	if _cochilo_em <= 0.0:
		_cochilo_em = COCHILA_OLHA
		_cochilo = _pode_cochilar()
		if _cochilo:
			_de = corpo.position
	return _cochilo

func _pode_cochilar() -> bool:
	if atencao.fase != Atencao.Fase.CALMO or vida < vida_cheia() or ataque.ativo() or _some > 0 or _empurrao > 0 or _brabo > 0 or not corpo.no_chao:
		return false
	if get("voltando") == true or Jogo.sem_amigos().size() > 1:  # de outra pessoa não se sabe pra onde ela olha
		return false
	var pessoa := Jogo.mais_perto(corpo.position)
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if pessoa == null or camera == null or corpo.position.distance_to(pessoa.corpo.position) < COCHILA_DE:
		return false
	var alto: float = dados()["caixa"].y
	var meio := corpo.position + Vector3.UP * alto * 0.5
	return Array(camera.get_frustum()).any(func(plano: Plane) -> bool: return plano.distance_to(meio) > COCHILA_BEIRA + alto)

func _physics_process(dt: float) -> void:
	if cochila and _cochilar(dt):
		return
	if _na_teia(dt):
		return
	if _trava > 0:
		_trava -= dt
		_de = corpo.position
		return
	_pensa_em -= dt
	_brabo = maxf(0.0, _brabo - dt)
	_dispara -= dt
	_alvejado -= dt
	_nao_chega -= dt
	_barrado = false
	var quer := _atacar(dt) if ataque.ativo() else _sumir_dali(dt) if _some > 0 else _decidir(dt)
	var queria := quer.length()
	ataque.descansar(dt)
	if ponto != null:
		ponto.passo(dt)
	if _empurrao > 0:
		_empurrao -= dt
		quer = _longe_de(_empurra_de) * 7.0
	if not ataque.ativo():
		quer = _desviar(quer, dt)
	_de = corpo.position
	var abre := _abrir_espaco()
	if _molha(corpo.position + abre * 0.2) or _molha(corpo.position + (quer + abre) * dt):  # empurrado pelo do lado, ninguém cai no lago
		abre = Vector3.ZERO
	corpo.mover(quer + abre, dt)
	if cerca.has_volume():
		var beira := Vector3(corpo.largura, 0, corpo.largura) / 2.0
		corpo.position = corpo.position.clamp(cerca.position + beira, cerca.end - beira)
		_ficar_no_curral()
	var andou := Vector2(corpo.position.x - _de.x, corpo.position.z - _de.z).length()
	if not ataque.ativo() and quer.length() > 0.5 and andou < quer.length() * dt * 0.3 and _desvio <= 0:
		_desvio = 0.7
		_lado = -1.0 if fauna.sorte.randf() < 0.5 else 1.0
	if _alvejado > 0 and not ataque.ativo():
		_ver_se_chega(_barrado or queria > 0.5 and andou < queria * dt * 0.3 or _desvio > 0, dt)
	_ritmo = lerpf(_ritmo, clampf(maxf(quer.length(), abre.length()) / 4.0, 0.0, 1.0), minf(1.0, dt * 8.0))
	if ataque.ativo():
		_virar(ataque.rumo, dt)
	elif _encara != Vector3.ZERO:
		_virar(_encara + quer * 0.15, dt)
	elif quer.length() > 0.1:
		_virar(quer, dt)
	_encara = Vector3.ZERO

# Devolve a velocidade desejada. Lobo tem a dele.
func _decidir(dt: float) -> Vector3:
	if dados()["arisco"]:
		var perigo: Variant = fauna.perigo_perto(self)
		if perigo != null:
			assustar(perigo)
		if estado == Estado.FOGE:
			if _dispara > 0 or _ate(foge_de).length() < SOSSEGA:
				return _longe_de(foge_de) * dados()["corrida"]
			_pastar()
		return _passear()
	var quer: Variant = atencao.passo(dt)
	return _passear() if quer == null else quer

# O que sabe de gente manda na pose; calmo, vale o jeito da vida dele.
func _jeito_de_agora() -> String:
	var calmo := "pasta" if _vivo != null and jeito == "" and estado == Estado.PASTA else jeito
	return JEITOS.get(atencao.fase, calmo) if atencao != null and vida > 0 else calmo

# Quanto ele enxerga agora, de 0 a 1: de cabeça baixa, comendo, repara menos.
func repara() -> float:
	return 0.7 if estado == Estado.PASTA else 1.0

# Aceita brigar com quem está aqui? Lobo de dia não sai da terra dele.
func briga_em(_p: Vector3) -> bool:
	return true

# Desistiu da briga: sai de perto de onde a pessoa estava.
func sossegar(de: Vector3) -> void:
	_avanca = false
	jeito = ""
	_ir_pra(corpo.position + _longe_de(de).rotated(Vector3.UP, fauna.sorte.randf_range(-0.7, 0.7)) * 6.0)
	_pensa_em = 4.0

func _frente() -> Vector3:
	return Vector3(sin(_modelo.rotation.y), 0, cos(_modelo.rotation.y))

func _passear() -> Vector3:
	if _pensa_em <= 0:
		_pensa_em = fauna.sorte.randf_range(1.8, 4.8)
		if fauna.sorte.randf() < 0.38:
			estado = Estado.PASTA
		else:
			var giro := fauna.sorte.randf() * TAU
			var vai := fauna.sorte.randf_range(2.0, 7.0)
			var pra := corpo.position + Vector3(cos(giro), 0, sin(giro)) * vai
			if casa != Vector3.INF and Fauna._distancia(pra, casa) > quintal:
				pra = corpo.position + _ate(casa).normalized() * vai
			_ir_pra(pra)
	var chefe := fauna.lider_de(self)
	if chefe != null and _ate(chefe.corpo.position).length() > 2.8:
		_ir_pra(chefe.corpo.position + Vector3(fauna.sorte.randf_range(-0.9, 0.9), 0, fauna.sorte.randf_range(-0.9, 0.9)))
	if estado != Estado.ANDA:
		if estado == Estado.ATENTO or estado == Estado.ATACA:
			_pastar()
		return Vector3.ZERO
	var falta := _ate(_destino)
	if falta.length() < 0.45:
		_pastar()
		return Vector3.ZERO
	return falta.normalized() * dados()["passeio"]

# Chega perto e começa o golpe; se é a vez de outro do bando, rodeia.
func _investir() -> Vector3:
	var pessoa := Jogo.mais_perto(corpo.position)
	if pessoa == null:
		return Vector3.ZERO
	var falta := _ate(pessoa.corpo.position)
	_avanca = ataque.pronto() and (_avanca or _tem_vez())
	if not _avanca:
		return _rodear(falta)
	var golpe := _golpe_da_vez()
	if falta.length() < golpe["de"]:
		if absf(pessoa.corpo.position.y - corpo.position.y) < Ataque.ALTURA:
			ataque.comecar(golpe)
		return Vector3.ZERO
	return falta.normalized() * dados()["corrida"]

func _golpe_da_vez() -> Dictionary:
	return dados()["golpe"]

func _atacar(dt: float) -> Vector3:
	var quer := ataque.passo(dt)
	_avanca = ataque.armado()
	return Vector3.ZERO if _molha(corpo.position + quer * dt + ataque.rumo * 0.3) else quer

# Do bando que está brigando por perto, bate um de cada vez; de quatro em diante, dois.
func _tem_vez() -> bool:
	var bando_todo := 1
	var batendo := 0
	for outro in fauna.bichos:
		if outro != self and outro.especie == especie and outro.estado == Estado.ATACA and _ate(outro.corpo.position).length() < BANDO_M:
			bando_todo += 1
			batendo += 1 if outro._avanca else 0
	return batendo < ceili(float(bando_todo) / UM_A_CADA)

func _rodear(falta: Vector3) -> Vector3:
	if falta.length() > RODA_M * 1.6:
		return falta.normalized() * dados()["corrida"]
	_encara = falta.normalized()
	var volta := _encara.rotated(Vector3.UP, PI / 2.0 * _lado)
	return (volta + _encara * clampf(falta.length() - RODA_M, -1.0, 1.0)).limit_length() * RODA

func assustar(de: Vector3, espalhar := true) -> void:
	estado = Estado.FOGE
	foge_de = de
	if espalhar and bando != 0:
		for outro: Animal in fauna.bichos:
			if outro != self and outro.bando == bando and outro.estado != Estado.FOGE and _ate(outro.corpo.position).length() < 8.0:
				outro.assustar(de, false)

# forca: 1, ou mais no golpe forte, que empurra mais longe. rende = false: quem matou comeu, não sobra nada.
# Quanto o golpe com esta coisa vale nele. Menos que 1, quem bateu precisa ver que arranhou só: `so_arranhou`.
func sofre(_com: StringName) -> float:
	return 1.0

func so_arranhou(_de: Vector3) -> void:
	pass

# Fica dourado: ver Dourado. Chefe não, nem quem não tem raro.
func dourar() -> void:
	if dourado == null and not dados().has("chefe") and not Raros.de(especie).is_empty():
		dourado = Dourado.new(self)
		add_child(dourado)

# Fingindo ser outra coisa: a tela não pode dizer que é bicho.
func disfarcado() -> bool:
	return false

# O golpe bate na casca do chefe e não tira nada? Quem mostra número de dano pergunta aqui antes; ele já faz a faísca, e fica bravo do mesmo jeito.
func resvala(de: Vector3) -> bool:
	if ponto == null or ponto.aberto:
		return false
	ponto.resvalar(de)
	if atencao != null and atencao.fase < Atencao.Fase.BRAVO:
		atencao.ultimo = de
		atencao.enfurecer()
	return true

func apanhar(dano: float, de: Vector3, forca := 1.0, rende := true) -> void:
	_cochilo = false
	_cochilo_em = COCHILA_OLHA
	if resvala(de):
		return
	vida -= dano
	var pesado: bool = dados().get("pesado", false)
	_empurrao = 0.0 if pesado else EMPURRAO_S * forca
	_empurra_de = de
	_treme = 0.25
	_trava = 0.0 if pesado else 0.06 * forca
	_pisca = PISCA_S
	_inclina = 1.0
	_forca = forca * (0.25 if pesado else 1.0)
	if forca > 1.0 and not dados().get("firme", false):
		ataque.interromper()
	Lascas.do_objeto(get_parent(), modelo(), corpo.position + Vector3(0, dados()["caixa"].y * 0.6, 0), _longe_de(de), vida <= 0)
	Sons.golpe(modelo(), corpo.position, vida <= 0)
	if vida <= 0:
		if rende:
			for id: String in ["carne", "pele"]:
				if dados()[id] > 0:
					Jogo.drops.soltar(StringName(id), dados()[id], corpo.position + (Vector3(0, 0.4, 0) if id == "carne" else Vector3(0.3, 0.4, 0.2)))
			if dados().has("sorteia"):
				var tem: Array = dados()["sorteia"]
				Jogo.drops.soltar(StringName(tem[fauna.sorte.randi() % tem.size()]), 1, corpo.position + Vector3(0, 0.4, 0))
			for id: String in dados().get("solta", {}):
				Jogo.drops.soltar(StringName(id), dados()["solta"][id], corpo.position + Vector3(fauna.sorte.randf_range(-0.8, 0.8), 0.5, fauna.sorte.randf_range(-0.8, 0.8)))
			Raros.apresentar(especie)
			Eventos.fez.emit("matou:" + especie, 1)
			if not dados()["arisco"]:
				Eventos.fez.emit("venceu", 1)
			Raros.soltar(self)
		morreu.emit(self)
		if _vivo != null:
			_plantar_quem_sumiu(_deve)
		_cair(_longe_de(de))
		queue_free()
	elif dados()["arisco"]:
		assustar(de)
	else:
		_brabo = BRABEZA_S
		atencao.ultimo = de
		atencao.enfurecer(not _calado)

# Uma flecha. Dói como qualquer golpe, mas só ele sabe de onde veio; o bando só vem se ele gritar.
func flechado(dano: float, de: Vector3, forca: float) -> void:
	_alvejado = ALVEJADO_S if ponto == null else 0.0  # chefe de dungeon não muda o jeito por causa dela
	_dispara = DISPARA_S
	_calado = not dados().get("grita", false)
	apanhar(dano, de, forca)
	if not _calado:
		for outro in fauna.bichos:
			if outro != self and bando != 0 and outro.bando == bando and outro.atencao != null and _ate(outro.corpo.position).length() < BANDO_M:
				outro._brabo = BRABEZA_S
				outro._alvejado = ALVEJADO_S
	_calado = false
	if vida > 0 and _nao_chega > 0 and not _alcanca(Jogo.mais_perto(corpo.position)):
		_desistir_da_flecha()

# Uma bateu do lado: o arisco dispara, e quem estava calmo vira pra olhar.
func ouvir_flecha(onde: Vector3, de: Vector3) -> void:
	if dados()["arisco"]:
		_dispara = DISPARA_S
		assustar(de)
	elif atencao.fase == Atencao.Fase.CALMO:
		atencao.desconfiar(onde)

func _alcanca(pessoa: Pessoa) -> bool:
	return pessoa != null and absf(pessoa.corpo.position.y - corpo.position.y) < Ataque.ALTURA and not _fora_da_cerca(pessoa)

# Quem mora numa sala de dungeon não sai dela: do corredor, a pessoa está fora do alcance.
func _fora_da_cerca(pessoa: Pessoa) -> bool:
	return not na_cerca(pessoa.corpo.position, 1.0)

# Este ponto é da sala dele? Quem anda solto está em casa em qualquer lugar.
func na_cerca(p: Vector3, folga := 0.0) -> bool:
	return not cerca.has_volume() or cerca.grow(folga).has_point(p) and (not curral.is_valid() or curral.call(p, folga))

# Ia sair pelo vão: fica no batente, e escorrega de lado se der.
func _ficar_no_curral() -> void:
	var pe := Vector3.UP * 0.1
	if not curral.is_valid() or na_cerca(corpo.position + pe) or not na_cerca(_de + pe):
		return
	var foi := corpo.position
	for p: Vector3 in [Vector3(foi.x, foi.y, _de.z), Vector3(_de.x, foi.y, foi.z), _de]:
		corpo.position = p
		if na_cerca(p + pe):
			return

# Levando flecha de quem está num lugar em que ele não chega, tenta um pouco e vai embora: ninguém fica parado servindo de alvo.
func _ver_se_chega(preso: bool, dt: float) -> void:
	if atencao == null or atencao.fase != Atencao.Fase.BRAVO or _some > 0:
		_tentando = 0.0
		return
	var pessoa := Jogo.mais_perto(corpo.position)
	var no_pe := pessoa != null and _ate(pessoa.corpo.position).length() < EMBAIXO and not _alcanca(pessoa)
	_tentando = _tentando + dt if preso or no_pe else maxf(0.0, _tentando - dt)
	if _tentando > DESISTE_S:
		_desistir_da_flecha()

func _desistir_da_flecha() -> void:
	_tentando = 0.0
	_nao_chega = LEMBRA_S
	_some = SOME_S
	_brabo = 0.0
	_avanca = false
	ataque.largar()

func _sumir_dali(dt: float) -> Vector3:
	_some -= dt
	var pessoa := Jogo.mais_perto(corpo.position)
	if _some <= 0 or pessoa == null:
		_some = 0.0
		if atencao != null:
			atencao.desistir()
		return Vector3.ZERO
	estado = Estado.FOGE
	foge_de = pessoa.corpo.position
	return _correr_de(foge_de)

func _correr_de(p: Vector3) -> Vector3:
	return _longe_de(p) * dados()["corrida"]

# O golpe dele chegou em alguém, e deu nisto.
func acertou(_pessoa: Pessoa, _deu: Escudo.Defesa) -> void:
	pass

# Apararam o golpe dele: é jogado pra trás, sem dano. O grandão só balança.
func cambalear(vinha: Vector3) -> void:
	var pesado: bool = dados().get("pesado", false)
	_empurrao = 0.0 if pesado else EMPURRAO_S * 0.7
	_empurra_de = corpo.position + vinha
	_inclina = 1.0
	_forca = 0.4 if pesado else 1.0

func _cair(pra: Vector3) -> void:
	BichoCaindo.tombar(self, _modelo, pra)

func _pastar() -> void:
	estado = Estado.PASTA

func _ir_pra(p: Vector3) -> void:
	estado = Estado.ANDA
	_destino = p

func _ate(p: Vector3) -> Vector3:
	return Vector3(p.x - corpo.position.x, 0, p.z - corpo.position.z)

# Ninguém fica dentro de ninguém: quanto mais perto do outro, mais força pra sair.
func _abrir_espaco() -> Vector3:
	var sai := Vector3.ZERO
	if dados().get("pesado", false):
		return sai
	for outro in fauna.bichos:
		if outro == self or absf(outro.corpo.position.y - corpo.position.y) > corpo.altura:
			continue
		var d := -_ate(outro.corpo.position)
		if d.length() < 0.01:  # nasceram no mesmo ponto: cada um pra um lado
			var giro := float(fauna.bichos.find(self)) * 2.4
			d = Vector3(cos(giro), 0, sin(giro)) * 0.01
		sai += d.normalized() * maxf(0.0, 1.0 - d.length() / maxf(ESPACO, (corpo.largura + outro.corpo.largura) / 2.0 + 0.3))
	return sai.limit_length() * ABRE

func _longe_de(p: Vector3) -> Vector3:
	var d := -_ate(p)
	return d.normalized() if d.length() > 0.01 else Vector3(cos(_passo), 0, sin(_passo))

# Bateu em parede, água ou beirada do mapa: contorna por um tempinho.
func _desviar(quer: Vector3, dt: float) -> Vector3:
	_desvio -= dt
	_boiando = caiu_na_agua() or _boiando and not corpo.no_chao   # no pulo pra fora ainda não está em terra
	if _boiando:
		return _ir_pra_beira(dt)
	if quer == Vector3.ZERO:
		return quer
	if _desvio > 0:
		quer = quer.rotated(Vector3.UP, _lado * 1.3)
	for tentativa: float in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]:
		var dir := quer.rotated(Vector3.UP, tentativa * _lado)
		# o passo de agora e um pouco à frente: só o de longe deixa cortar quina de lago
		if not _molha(corpo.position + dir * dt) and not _molha(corpo.position + dir * dt * 1.5 + dir.normalized() * 0.5):
			return dir
	return Vector3.ZERO

# Bicho de terra não entra na água sozinho, mas pancada empurra. É água de verdade nos pés: caverna embaixo de lago não conta, nem quem mora em dungeon.
func caiu_na_agua() -> bool:
	if cerca.has_volume() or not _molha(corpo.position):
		return false
	var pe := Vector3i((corpo.position + Vector3.UP * 0.1).floor())
	return corpo.mundo.agua(pe) > 0 or corpo.mundo.agua(pe + Vector3i.DOWN) > 0

# Boia e vai pra beira mais perto: em volta dele tudo é água, e desviar não sairia do lugar.
func _ir_pra_beira(dt: float) -> Vector3:
	corpo.pular()
	_beira_em -= dt
	if _beira == Vector3.ZERO or _beira_em <= 0.0:
		_beira_em = 0.5
		_beira = _achar_a_beira()
	return _beira * BOIANDO

func _achar_a_beira() -> Vector3:
	for r in range(1, MARGEM + 1):
		for k in 12:
			var pra := Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 12.0)
			var p := corpo.position + pra * r
			if not _molha(p) and absf(corpo.mundo.altura(floori(p.x), floori(p.z)) - corpo.position.y) < 3.0:
				return pra
	return _ate(casa).normalized() if casa != Vector3.INF else Vector3.ZERO

func _molha(p: Vector3) -> bool:
	var c := Vector3i(floori(p.x), Mundo.NIVEL_AGUA, floori(p.z))
	var pe := Vector3i(floori(p.x), floori(corpo.position.y + 0.1), floori(p.z))
	return not Mundo.dentro(c) or pe.y > Mundo.NIVEL_AGUA - 3 and corpo.mundo.bloco(c) == Mundo.Bloco.AGUA or maxi(corpo.mundo.agua(pe), corpo.mundo.agua(pe + Vector3i.DOWN)) >= Mundo.CAINDO

func _virar(pra: Vector3, dt: float) -> void:
	_modelo.rotation.y = lerp_angle(_modelo.rotation.y, atan2(pra.x, pra.z), minf(1.0, dt * 8.0))

# Desenho: entre dois passos da física, como o jogador.
func _process(dt: float) -> void:
	if _cochilo:
		return
	var onde := _de.lerp(corpo.position, Engine.get_physics_interpolation_fraction())
	position = Vector3(onde.x, lerpf(position.y, onde.y, 1.0 - exp(-14.0 * dt)), onde.z)
	corpo.mundo.sombrear(_modelo, corpo.position)
	_treme = maxf(0.0, _treme - dt)
	_inclina = maxf(0.0, _inclina - dt / INCLINA_S)
	_animar(dt)
	if ritmo != null:
		_segurar(dt)
	if _marca != null:
		_marca.passar(ataque)
		_tontura.passar(ataque, _modelo, dt)
	if _olhos != null:
		_olhos.passar(atencao)
	_piscar(dt)

# Segurando o golpe no alto, o corpo inteiro se encolhe e treme: é o que diz que ainda não é agora.
func _segurar(dt: float) -> void:
	var antes := _encolhe
	_encolhe = move_toward(_encolhe, 1.0 if vida > 0 and ataque.segurando() else 0.0, dt / 0.12)
	if antes == 0.0 and _encolhe == 0.0:
		return
	if antes == 0.0:
		Sons.tocar("estica", corpo.position)
	var treme := sin(Time.get_ticks_msec() * 0.045)
	_modelo.scale = Vector3.ONE.lerp(Vector3(1.17 - treme * 0.03, 0.77 + treme * 0.03, 1.17 - treme * 0.03), _encolhe)
	_modelo.rotation.z += treme * 0.06 * _encolhe

func _animar(dt: float) -> void:
	var cai := _tombo()
	_modelo.position = Vector3.ZERO
	_modelo.rotation.x = cai.z * 0.8
	_modelo.rotation.z = -cai.x * 0.8 + sin(_treme * 60.0) * _treme * 0.25
	_deve += dt
	if _hora_da_pose():
		_animar_vivo(_deve)

# Pra que lado o corpo balança com a pancada, contado da frente dele (rad).
func _tombo() -> Vector3:
	return _longe_de(_empurra_de).rotated(Vector3.UP, -_modelo.rotation.y) * sin(_inclina * PI) * 0.38 * _forca if _inclina > 0 else Vector3.ZERO

# ---------- pele inteira
static func _corpo_de(qual: String) -> CorpoVivo:
	match qual:
		"goblin": return CorpoDeGoblin.new()
		"ogro": return CorpoDeOgro.new()
		"golem": return CorpoDeGolem.new()
		"rei_da_mina": return CorpoDoRei.new()
		"javali": return CorpoDeJavali.new()
		"cervo": return CorpoDeCervo.new()
		"coelho": return CorpoDeCoelho.new()
		"slime": return CorpoDeSlime.new()
		"aranha": return CorpoDeAranha.new()
		"sapo": return CorpoDeSapo.new()
		"morcego": return CorpoDeMorcego.new()
		"raposa": return CorpoDeRaposa.new()
		"mimico": return CorpoDeMimico.new()
		"cavaleiro": return CorpoDeCavaleiro.new()
		"cabra": return CorpoDeCabra.new()
		"slime_rei": return CorpoDoSlimeRei.new()
	return CorpoDeLobo.new()

func _hora_da_pose() -> bool:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null:
		return true
	var meio := global_position + Vector3.UP * 0.6
	var a_vista := true
	var beira := maxf(POSE_BEIRA, dados()["caixa"].y * 1.5)  # o grandão aparece de mais longe da beirada
	for plano in camera.get_frustum():
		a_vista = a_vista and plano.distance_to(meio) < beira
	return hora_da_pose(camera.global_position.distance_to(meio), a_vista, Engine.get_process_frames(), get_index(), _em_paz())

# Nada nele mudou desde a última pose: nem o lugar, nem apanhou, nem vai bater. Quem começa a se mexer tem a pose no mesmo quadro, senão a pata presa vai com o corpo.
func _em_paz() -> bool:
	return _vivo.quieto() and _inclina <= 0.0 and not ataque.ativo() and _pose_em.is_equal_approx(position)

# vez = quem ele é na fila: os de longe não caem todos no mesmo quadro.
static func hora_da_pose(longe: float, a_vista: bool, quadro: int, vez: int, quieto := false) -> bool:
	return a_vista and (quadro + vez) % (1 if longe < (POSE_CALMO if quieto else POSE_PERTO) else 2 if longe < POSE_LONGE else 3) == 0

# Do espaço do desenho dele pro do mundo.
func no_mundo() -> Transform3D:
	return Transform3D(Basis.from_euler(_modelo.rotation).scaled(_modelo.scale), position)

# Fora da tela a pose não se faz. Quem volta a aparecer, ou morre lá, põe os pés no lugar antes: quem nunca apareceu não tem lugar nenhum pra eles.
func _plantar_quem_sumiu(dt: float) -> void:
	if _pose_em == Vector3.INF or dt > POSE_SUMIU_S or _pose_em.distance_to(position) > maxf(1.5, dt * 14.0):
		_vivo.plantar(no_mundo(), _chao_em)
		_pose_em = position

func _animar_vivo(dt: float) -> void:
	var onde := no_mundo()
	_plantar_quem_sumiu(dt)
	var anda := (position - _pose_em) / maxf(dt, 0.001)
	_pose_em = position
	_deve = 0.0
	_vivo.posar("enrolado" if enrolado > 0 and vida > 0 else _jeito_de_agora(), ataque, atencao.raiva if atencao != null else 0.0, dt)
	_vivo.passar(dt, onde, anda, _chao_em)

# O topo do chão perto da altura y, com meio bloco e escada. O que é bloco inteiro fica guardado por um instante: as quatro patas perguntam da mesma coluna.
func _chao_em(x: float, z: float, y: float) -> float:
	var celula := Vector3i(floori(x), floori(y + 1.3), floori(z))
	if Jogo.tempo > _colunas_ate or Jogo.tempo < _colunas_ate - 1.0:
		_colunas.clear()
		_colunas_ate = Jogo.tempo + 0.25
	if _colunas.has(celula):
		return _colunas[celula]
	for b in range(celula.y, celula.y - 4, -1):
		var c := Vector3i(celula.x, b - 1, celula.z)
		if not corpo.mundo.solido(c):
			continue
		if corpo.mundo.bloco(c) < Formas.DE:
			if corpo.mundo.solido(c + Vector3i.UP) and corpo.mundo.bloco(c + Vector3i.UP) < Formas.DE:
				continue
			_colunas[celula] = float(b)
			return b
		var topo := -1.0
		for q in Formas.caixas(corpo.mundo, c):
			if x - c.x >= q.position.x and x - c.x <= q.end.x and z - c.z >= q.position.z and z - c.z <= q.end.z:
				topo = maxf(topo, q.end.y)
		if topo >= 0.0:
			return c.y + topo
	return y

static func branco() -> TintaLisa:
	if _branco == null:
		_branco = TintaLisa.new(Color(1, 0.92, 0.75, 0.05))
	return _branco

func _piscar(dt: float) -> void:
	if _pisca <= 0:
		return
	_pisca -= dt
	if _vivo != null:
		_vivo.corpo.pintar(&"pisca", CLARAO if _pisca > 0 else 0.0)
		return
	for m: MeshInstance3D in _partes.values():
		m.material_overlay = branco() if _pisca > 0 else null
