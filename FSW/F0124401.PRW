#Include "Protheus.ch"

//MIT031 / ID244 - lista da Classificacao do e-mail da Natalya (13/11/2026 17:21, "conforme falamos"):
//6 opcoes, SEM Estoque. Substitui a lista de 7 do WhatsApp (13/11 15:21).
//Chamado 001033 (03/12/2026): volta o 9 - Outros (pedido da Isabel, 02/12/2026), aceito em qualquer tipo de produto,
//sem Ordem Interna, sem Gera Estoque e sem Cont. Unitar, como era na pratica antes da MIT031 (o FS_L010511 nao existia).
#DEFINE F244_LISTA     "1;2;3;4;5;6;9"
//texto do combo: o X3_CBOX tem 128 posicoes no dicionario da CAOA; "Ordem Interna" abreviado para "OI".
//Com o 9 - Outros a lista passaria de 128 (137): os " - " viraram "-" (125). Os codigos e as palavras nao mudaram.
#DEFINE F244_CBOX      "1=OI-Ativo/Imobilizado;2=OI-Uso/Consumo;3=OI-Servico;4=OI-Projeto em Andamento;5=Uso/Consumo-Sem OI;6=Servico-Sem OI;9=Outros"
//codigo do Ativo (Cont. Unitar obrigatorio e "Ativo sem OI nao dispara TES")
#DEFINE F244_ATIVO     "1"
//codigos que exigem Gera Estoque (*_XMOVEST), fora das filiais do CMV_TESINT: os de Uso/Consumo
#DEFINE F244_GERAEST   "2;5"
//codigos que exigem Cont. Unitar (*_XDESATV)
#DEFINE F244_CONTUNIT  "1"
//codigos que exigem Ordem Interna (Item Contabil) - documentos no FS_C012442
#DEFINE F244_EXIGEOI   "1;2;3;4"
//codigos aceitos por tipo de produto (B1_TIPO) - e-mail de 13/11/2026 17:21
//Chamado 001033: o 9 - Outros e aceito em todos os tipos (o ultimo codigo de cada linha)
#DEFINE F244_TIPO_AI   "1;4;9"
#DEFINE F244_TIPO_MC   "2;4;5;9"
//SV: o e-mail diz "2, 4 e 6"; pela lista o Servico com OI e o 3 (o 2 e Uso/Consumo). Adotado 3/4/6 - A CONFIRMAR.
//Se a CAOA confirmar "2, 4 e 6", trocar so esta linha.
#DEFINE F244_TIPO_SV   "3;4;6;9"
//gatilho da Classificacao pelo tipo do produto
#DEFINE F244_GAT_AI    "1"
#DEFINE F244_GAT_SV    "6"

/*/{Protheus.doc} F0124401
MIT031 / ID244 - TES Inteligente - Ordem Interna.
Regras centrais da Classificacao (C1_XTPSC e copias C8_XTPSC, C7_XTPSC, CNB_XTPSC, CNE_XTPSC, DKD_XTPSC, BM_XTPSC e
a classificacao da regra da TES Inteligente, FM_XTPSC). Os pontos de entrada e validacoes chamam esta funcao em vez
de comparar codigos fixos, para que uma mudanca na lista fique num lugar so (os #DEFINE acima).

Lista (e-mail da Natalya, 13/11/2026 17:21):
  1=Ordem Interna - Ativo/Imobilizado       (era o 2 - Ativo Fixo)
  2=Ordem Interna - Uso/Consumo
  3=Ordem Interna - Servico
  4=Ordem Interna - Projeto em Andamento
  5=Uso/Consumo - Sem Ordem Interna         (era o 4)
  6=Servico - Sem Ordem Interna             (era o 5)
  9=Outros                                  (voltou no chamado 001033, 03/12/2026: qualquer tipo de produto,
                                            sem Ordem Interna, sem Gera Estoque e sem Cont. Unitar)
Sairam: 1 Estoque e 3 Contingencia (conversao dos gravados na F0124402).

Acoes (cAcao):
  "LISTA"                     -> codigos validos ("1;2;3;4;5;6;9")
  "CBOX"                      -> texto do combo (X3_CBOX) com as 7 opcoes, abreviado (125 de 128 posicoes)
  "VALIDO"   (cClassif)       -> .T. se o codigo existe na lista
  "DESCR"    (cClassif)       -> descricao do codigo ("" se nao existe)
  "GERAEST"  (cClassif)       -> .T. se o codigo exige Gera Estoque (*_XMOVEST): 2 e 5
  "CONTUNIT" (cClassif)       -> .T. se o codigo exige Cont. Unitar (*_XDESATV): 1
  "VALIDCU"  (cClassif, cProduto, cDesatv) -> .F. (com Help) se o item do pedido de compras exige o Cont. Unitar
                                 (C7_XDESATV) e ele esta vazio: classificacao do Ativo ou produto do tipo AI. No
                                 encerramento da medicao vale so a classificacao (chamado 001066, 11/12/2026).
  "FILEXC"   (cFilial)        -> .T. se a filial esta no CMV_TESINT (Gera Estoque nao exigido nem copiado).
                                 O chamador passa AllTrim(xFilial(...)), como ja fazia antes (ID 237).
  "TIPOS"    (cTipo)          -> codigos aceitos para o B1_TIPO ("" = sem restricao)
  "TIPOOK"   (cTipo, cClassif)-> .T. se o codigo e aceito para o B1_TIPO (AI 1/4/9; MC 2/4/5/9; SV 3/4/6/9)
  "GATILHO"  (cTipo)          -> codigo sugerido pelo gatilho da Classificacao (AI 1; SV 6; demais vazio)
  "EXIGEOI"  (cClassif)       -> .T. se o codigo exige Ordem Interna (1, 2, 3 e 4)
  "VALIDOI"  (cClassif, cOrigem, cItemCta, cRateio) -> .F. (com Help) se a classificacao exige Ordem Interna
                                 (1, 2, 3, 4), o documento (SC1, SC7, CNB, CNE) esta no FS_C012442 e o Item
                                 Contabil esta vazio. Linha com rateio ("1") nao e validada na linha.
  "TESOI"    (cClassif, cOrigem, cItemCta) -> .F. se for Ativo (1) sem Item Contabil: o motor da TES
                                 Inteligente (ZFATF042) nao sugere TES.
Ordem Interna = Item Contabil (C1_ITEMCTA, C7_ITEMCTA, CNB_ITEMCT, CNE_ITEMCT, D1_ITEMCTA) - CAOA, 13/11/2026.

@type    User Function
@author  TOTVS
@since   13/11/2026
@param   cAcao, character, acao (ver acima)
@param   xPar1, any, primeiro parametro da acao
@param   xPar2, any, segundo parametro da acao
@param   xPar3, any, terceiro parametro da acao
@param   xPar4, any, quarto parametro da acao
@return  any, conforme a acao
/*/
User Function F0124401(cAcao, xPar1, xPar2, xPar3, xPar4)

	Local xRet := Nil

	cAcao := Upper(AllTrim(cValToChar(cAcao)))

	Do Case
	Case cAcao == "LISTA"
		xRet := F244_LISTA

	Case cAcao == "CBOX"
		xRet := F244_CBOX

	Case cAcao == "VALIDO"
		xRet := fNaLista(xPar1, F244_LISTA)

	Case cAcao == "DESCR"
		xRet := fDescr(xPar1)

	Case cAcao == "GERAEST"
		xRet := fNaLista(xPar1, F244_GERAEST)

	Case cAcao == "CONTUNIT"
		xRet := fNaLista(xPar1, F244_CONTUNIT)

	Case cAcao == "VALIDCU"
		xRet := fValidCU(xPar1, xPar2, xPar3)

	Case cAcao == "FILEXC"
		//mesma regra do ID 237: AllTrim(xFilial()) $ CMV_TESINT
		xRet := AllTrim(cValToChar(xPar1)) $ AllTrim(SuperGetMV("CMV_TESINT", .F., "20102001;20103003"))

	Case cAcao == "TIPOS"
		xRet := fTipos(xPar1)

	Case cAcao == "TIPOOK"
		xRet := Empty(fTipos(xPar1)) .Or. fNaLista(xPar2, fTipos(xPar1))

	Case cAcao == "GATILHO"
		xRet := fGatilho(xPar1)

	Case cAcao == "EXIGEOI"
		xRet := fNaLista(xPar1, F244_EXIGEOI)

	Case cAcao == "VALIDOI"
		xRet := fValidOI(xPar1, xPar2, xPar3, xPar4)

	Case cAcao == "TESOI"
		xRet := fTesOI(xPar1, xPar2, xPar3)

	EndCase

Return xRet

//codigo dentro da lista "a;b;c" (comparacao exata, nunca por prefixo)
Static Function fNaLista(xClassif, cLista)
	Local cCod := AllTrim(cValToChar(xClassif))
Return !Empty(cCod) .And. (";" + cCod + ";") $ (";" + cLista + ";")

//codigos aceitos por tipo de produto (B1_TIPO) - #DEFINE F244_TIPO_* no topo
Static Function fTipos(xTipo)
	Local cTipo := Upper(AllTrim(cValToChar(xTipo)))
	Local cRet  := ""

	Do Case
	Case cTipo == "AI"
		cRet := F244_TIPO_AI
	Case cTipo == "MC"
		cRet := F244_TIPO_MC
	Case cTipo == "SV"
		cRet := F244_TIPO_SV
	EndCase

Return cRet

//codigo sugerido pelo gatilho da Classificacao (U_F0105101) - #DEFINE F244_GAT_* no topo
Static Function fGatilho(xTipo)
	Local cTipo := Upper(AllTrim(cValToChar(xTipo)))
	Local cRet  := ""

	Do Case
	Case cTipo == "AI"
		cRet := F244_GAT_AI
	Case cTipo == "SV"
		cRet := F244_GAT_SV
	EndCase

Return cRet

Static Function fDescr(xClassif)
	Local aDes := fOpcoes()
	Local cCod := AllTrim(cValToChar(xClassif))
	Local nPos := AScan(aDes, {|x| x[1] == cCod})
Return IIf(nPos > 0, aDes[nPos][2], "")

Static Function fOpcoes()
Return {{"1", "Ordem Interna - Ativo/Imobilizado"},;
	{"2", "Ordem Interna - Uso/Consumo"},;
	{"3", "Ordem Interna - Servico"},;
	{"4", "Ordem Interna - Projeto em Andamento"},;
	{"5", "Uso/Consumo - Sem Ordem Interna"},;
	{"6", "Servico - Sem Ordem Interna"},;
	{"9", "Outros"}}

/*
Ordem Interna = Item Contabil (resposta da CAOA, 13/11/2026 15:43: "pode usar o campo C1_ITEMCTA"; 15:53: "C7_ITEMCTA";
15:56-15:59: obrigatoria na SC e no PC).
Obrigatoria nas classificacoes 1, 2, 3 e 4, em todas as filiais; dispensada em 5 e 6.
Documentos em que a obrigatoriedade vale: parametro FS_C012442 (padrao "SC1;SC7;CNB;CNE" = solicitacao, pedido,
contrato e medicao). Para exigir so no pedido, basta tirar o SC1 do parametro, sem mexer no fonte.
Linha com rateio (cRateio = "1"): o item contabil fica no rateio, nao na linha; a validacao nao e feita na linha.
cItemCta Nil = o campo nao esta na tela (nao usado no dicionario): nao valida.
*/
Static Function fValidOI(xClassif, cOrigem, xItemCta, xRateio)
	Local lRet  := .T.
	Local cDocs := AllTrim(SuperGetMV("FS_C012442", .F., "SC1;SC7;CNB;CNE"))
	Local cOrig := Upper(AllTrim(cValToChar(cOrigem)))

	If fNaLista(xClassif, F244_EXIGEOI) .And. !Empty(cOrig) .And. (";" + cOrig + ";") $ (";" + cDocs + ";") .And.;
			AllTrim(cValToChar(xRateio)) != "1" .And. ValType(xItemCta) == "C" .And. Empty(xItemCta)
		lRet := .F.
		Help(Nil, Nil, "Ordem Interna", Nil, "A classificacao " + AllTrim(cValToChar(xClassif)) + " - " + fDescr(xClassif) +;
			" exige a Ordem Interna (Item Contabil).", 1, 0, Nil, Nil, Nil, Nil, Nil,;
			{"Informe o Item Contabil (Ordem Interna) na linha ou use uma classificacao sem Ordem Interna."})
	EndIf

Return lRet

/*
Chamado 001066 (11/12/2026) - Cont. Unitar (C7_XDESATV) obrigatorio no pedido de compras quando a classificacao e a do
Ativo (F244_CONTUNIT) ou quando o produto e do tipo AI (B1_TIPO). Chamada na linha (MT120LOK) e na confirmacao (MT120OK).
No encerramento da medicao o pedido nasce do contrato, sem tela para corrigir: vale so a classificacao, que e a regra ja
cobrada na planilha do contrato (CNTA300_PE).
*/
Static Function fValidCU(xClassif, xProduto, xDesatv)
	Local lRet   := .T.
	Local lExige := .F.
	Local cProd  := cValToChar(xProduto)

	If Empty(xDesatv)
		lExige := fNaLista(xClassif, F244_CONTUNIT)
		If !lExige .And. !FwIsInCallStack("CN121Encerr")
			lExige := AllTrim(Posicione("SB1", 1, xFilial("SB1") + cProd, "B1_TIPO")) == "AI"
		EndIf
		If lExige
			lRet := .F.
			Help(Nil, Nil, "Cont. Unitar", Nil, "Cont. Unitar nao informado para o item de Ativo Imobilizado " +;
				AllTrim(cProd) + ".", 1, 0, Nil, Nil, Nil, Nil, Nil,;
				{"Informe o campo Cont. Unitar (Sim ou Nao) na linha do produto " + AllTrim(cProd) + "."})
		EndIf
	EndIf

Return lRet

/*
Motor da TES Inteligente (U_fsTesInt / ZFATF042) - MIT, reuniao de 11/11/2026: Ativo sem OI nao dispara TES.
Classificacao do Ativo (F244_ATIVO = 1, Ordem Interna - Ativo/Imobilizado) sem Item Contabil: devolve .F. e o motor
nao sugere TES.
*/
Static Function fTesOI(xClassif, cOrigem, xItemCta)
	Local lRet := .T.

	If AllTrim(cValToChar(xClassif)) == F244_ATIVO .And. Empty(cValToChar(xItemCta))
		lRet := .F.
	EndIf

Return lRet
