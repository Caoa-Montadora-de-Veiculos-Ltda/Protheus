#Include "Totvs.ch"
#Include "PRTopDef.ch"
#Include "FWMVCDef.ch"

//-----------------------------------------------------------------------------
/*
============================================================================
Programa    : F0123001
Modulo      : SIGAFIN (Financeiro)
Objetivo    : Transferencia parcial/total de creditos (NCC/RA) do cliente de
              origem para o Cliente/Loja de destino (o mesmo cliente em outra
              loja ou um cliente diferente), com opcao de Gerar Adiantamento
              ou baixar titulo de NF no destino. Inclui historico expandido,
              resumo Origem x Destino e estorno integro (F0123002).
              09/2026: incluida a pergunta Cliente Destino na tela de filtros
              - antes o destino era sempre o proprio Cliente Origem. Removida
              a validacao de cliente por titulo na filial (VldCliFil); a tela
              de filtros exige Cliente/Loja de Origem e Destino cadastrados
              (VldCadCli - destino tambem nao pode estar bloqueado),
              credito em aberto na origem e, na Baixa de NF,
              titulo de NF em aberto no destino (TemTitulo).
Autor       : Odair Junior
Data        : 08/2026

Campos customizados necessarios (SX2/SX3):
  SE1 (Titulos a Receber)
    E1_XCHTRF   C(15)  - Chave de agrupamento da transferencia
  SE5 (Baixas)
    E5_XCHTRF   C(15)  - Chave de agrupamento da transferencia
	
ATENCAO: OS CAMPOS ABAIXO FORAM REMOVIDOS DO DICIONARIO:
    E1_XORICLI  C(06)  - Cliente de origem
    E1_XORILOJ  C(02)  - Loja do cliente de origem
    E5_HISTX    Memo   - Historico expandido 

Rotinas padrao utilizadas (MSExecAuto):
  Fina070 - Baixa de titulos a receber
  Fina040 - Inclusao/Cancelamento de titulo a receber (Adiantamento/Memo).
            Trocado de Fina030 para Fina040 em 09/2026: Fina030 nao e a
            rotina padrao documentada de inclusao a receber e causava erro
            interno ("type mismatch on compare" em FINA030.PRX) ao gerar
            o Adiantamento - Fina040 e a rotina padrao TOTVS para isso.
============================================================================
*/
//-----------------------------------------------------------------------------

Static cPicVlr := "" as Character

// Dados da tela de parametros (xGetParams/ParamBox), compartilhados entre
// as funcoes do fonte sem a necessidade de variaveis Private ou passagem
// explicita por parametro. Indices definidos acima (DEF_CLIORI..DEF_CONTAADT).
Static __aParam As Array

#DEFINE FS_TIPO_NCC     "NCC"
#DEFINE FS_TIPO_RA      "RA"
#DEFINE FS_OP_GERANCC   1     // Gerar titulo NCC no destino
#DEFINE FS_OP_BAIXANF   2     // Baixar titulo de NF destino
#DEFINE DEF_CLIORI      1     // Cliente Origem
#DEFINE DEF_LOJORI      2     // Loja Origem
#DEFINE DEF_CLIDES      3     // Cliente Destino
#DEFINE DEF_LOJDES      4     // Loja Destino
#DEFINE DEF_TPCRED      5     // Tipo de Credito (NCC/RA)
#DEFINE DEF_EMIDE       6     // Emissao De
#DEFINE DEF_EMIATE      7     // Emissao Ate
#DEFINE DEF_OPERDES     8     // Operacao Destino (Adiantamento/Baixa NF)
#DEFINE DEF_NATCRED     9     // Natureza de Credito (Adiantamento)
#DEFINE DEF_XTPSAP		10    // Tip Doc CAOA
#DEFINE DEF_XNUMATR    	11    // Numero de Atribuicao
#DEFINE DEF_XREFER		12    // Referencia
#DEFINE DEF_XCODRAZ		13    // Codigo Razao Especial
#DEFINE DEF_XFORMA		14    // Forma de Recebimento
#DEFINE DEF_XEMP		15    // Empresa do titulo NCC (E1_XEMP) - Chamado 001070
#DEFINE DEF_XDIVIS		16    // Divisao do titulo NCC (E1_XDIVIS) - Chamado 001070
#DEFINE DEF_XFIL		17    // Filial do titulo NCC (E1_XFIL) - Chamado 001070
#DEFINE DEF_TAMARRAY    17    // Tamanho do array - Deve refletir a quantidade de defines (informações) acima
//-----------------------------------------------------------------------------
/*/{Protheus.doc} F0123001
Ponto de entrada da rotina (menu SIGAFIN). Coleta os parametros da operacao
e abre a tela principal de transferencia.
@type Function User
@author Odair Junior
@since 08/2026
/*/
//-----------------------------------------------------------------------------
User Function F0123001()
	Local aArea			as Array
	Local aBkpARot		as Array
	Local aRet 			as Array

	Private cPastaErro 	:= "C:\TOTVS_LOG\"
	Private cNomeErro  	:= "F0123001_" + dToS(Date()) + "_" + StrTran(Time(), ":", "-") + ".txt"
	Private cTextoErro 	:= ""
	Private	cTextoMens	:= ""
	Private cAdvFilter	:= ""

	Private lMsErroAuto    := .F.
	Private lAutoErrNoFile := .T.
	Private lMsHelpAuto    := .T.

	Private aRotina := {} as Array

	aArea    := FWGetArea()
	aBkpARot := aRotina
	aRet     := {}
	cPicVlr  := PesqPict("SE1", "E1_VALOR")

	If !ExistDir(cPastaErro)
		MakeDir(cPastaErro)
	EndIf

	If xGetParams(@aRet)
		fMontaTela()
	EndIf

	FwFreeArray(__aParam)
	__aParam := Nil

	aRotina := aBkpARot
	FWRestArea(aArea)
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} xGetParams
Tela de parametros (ParamBox): Cliente/Loja de Origem, Cliente/Loja de
Destino, Tipo de Credito (NCC/RA), periodo de Emissao e a operacao a
realizar no destino (Adiantamento/Memo ou Baixa de titulo de NF).
@type Function Static
@param aRet, array, por referencia - recebe os valores confirmados no
        ParamBox (Cliente/Loja Origem, Cliente/Loja Destino, Tipo Credito,
        periodo Emissao, Operacao Destino)
@author Odair Junior
@since 08/2026
@history 07/10/2026	,Plinio Ribeiro	,Ajustes MIT031
@return logical, lRet, .T. se o usuario confirmou os parametros (clientes
cadastrados - VldCadCli -, com titulos a processar na origem/destino -
TemTitulo - e, quando aplicavel,
Natureza/Banco/Agencia validos - as duas telas reabrem em loop ate os
dados ficarem validos); .F. se cancelou
/*/
//-----------------------------------------------------------------------------
Static Function xGetParams(aRet as array) as Logical
	// Os dados desta tela ficam no array estatico __aParam (ver DEFINE
	// DEF_CLIORI..DEF_CONTAADT), compartilhado com as demais funcoes do fonte.
	Local aItensOD  as Array
	Local aItensTC  as Array
	Local aPergs    as Array
	Local aFiltro	as Array
	Local lRet      as Logical
	Local xOperDes // idem
	Local xTpCred // ParamBox pode devolver indice (N) ou texto do item (C)

	aRet    := {}
	lRet    := .F.

	//Garante que sempre vai estar no tamanho correto para uso
	If __aParam == Nil
		__aParam := Array(DEF_TAMARRAY)
	EndIf

	__aParam[DEF_NATCRED] := PadR(SuperGetMV("FS_C012301",.F.,"10108"),GetSx3Cache("E1_NATUREZ","X3_TAMANHO"))

	If !VldNaturez(__aParam[DEF_NATCRED])
		Return .F.
	EndIf

	__aParam[DEF_CLIORI]  := Space(GetSx3Cache("E1_CLIENTE","X3_TAMANHO"))
	__aParam[DEF_LOJORI]  := Space(GetSx3Cache("E1_LOJA",	"X3_TAMANHO"))
	__aParam[DEF_CLIDES]  := __aParam[DEF_CLIORI]
	__aParam[DEF_LOJDES]  := __aParam[DEF_LOJORI]
	__aParam[DEF_TPCRED]  := 1
	__aParam[DEF_EMIDE]   := Date() - 30
	__aParam[DEF_EMIATE]  := Date()
	__aParam[DEF_OPERDES] := 1

	aItensTC := {"Todos", "NCC", "RA"}
	aItensOD := {"Gerar titulo NCC", "Baixar titulo de NF destino"}

	// Reabre a tela de filtros em loop, ja com os valores digitados, ate
	// Cliente/Loja de Origem e Destino existirem no cadastro (VldCadCli) e
	// existirem titulos para processar (TemTitulo); so sai sem processar se
	// o usuario cancelar.
	While !lRet

		aPergs := {}
		aRet   := {}

		aFiltro:= { {17, {||fAdvFilter()}	, 'Filtros avançados'} }

		aAdd(aPergs, {1, "Cliente Origem"   , __aParam[DEF_CLIORI] 	, "", ".T.", "SA1"	, ".T.", 40	, .T.})	// 01
		aAdd(aPergs, {1, "Loja Origem"      , __aParam[DEF_LOJORI] 	, "", ".T.", ""   	, ".T.", 15	, .T.})	// 02
		aAdd(aPergs, {1, "Cliente Destino"  , __aParam[DEF_CLIDES] 	, "", ".T.", "SA1"	, ".T.", 40	, .T.})	// 03
		aAdd(aPergs, {1, "Loja Destino"     , __aParam[DEF_LOJDES] 	, "", ".T.", ""   	, ".T.", 15	, .T.})	// 04
		aAdd(aPergs, {2, "Tipo de Credito"  , __aParam[DEF_TPCRED] 	, aItensTC	, 60	, ""		, .T.})	// 05
		aAdd(aPergs, {1, "Emissao De"       , __aParam[DEF_EMIDE] 	, "", ".T."	, ""	, ".T."	, 60, .T.})	// 06
		aAdd(aPergs, {1, "Emissao Ate"      , __aParam[DEF_EMIATE]	, "", ".T."	, ""	, ".T."	, 60, .T.})	// 07
		aAdd(aPergs, {2, "Operacao Destino" , __aParam[DEF_OPERDES]	, aItensOD	,100	, ""		, .T.})	// 08

		// lCanSave/lUserSave desativados: ParamBox nao deve lembrar valores entre chamadas.
		If !ParamBox(aPergs, "Filtro", @aRet, , aFiltro, .T., 0, 0, , , .F., .F.)
			Exit
		EndIf

		__aParam[DEF_CLIORI] := aRet[1] // Cliente Origem
		__aParam[DEF_LOJORI] := aRet[2] // Loja Origem
		__aParam[DEF_CLIDES] := aRet[3] // Cliente Destino (pode ser diferente do Cliente Origem)
		__aParam[DEF_LOJDES] := aRet[4] // Loja Destino
		xTpCred              := aRet[5] // Tipo Credito
		__aParam[DEF_EMIDE]  := aRet[6] // Emissao De
		__aParam[DEF_EMIATE] := aRet[7] // Emissao Ate
		xOperDes             := aRet[8] // Operacao Destino

		// Normaliza para indice numerico (combo pode devolver indice ou texto) -
		// ja aqui, para a tela reabrir com o item escolhido pelo usuario.
		If ValType(xTpCred) == "C"
			__aParam[DEF_TPCRED] := AScan(aItensTC, {|x| AllTrim(x) == AllTrim(xTpCred)})
		Else
			__aParam[DEF_TPCRED] := xTpCred
		EndIf
		If ValType(xOperDes) == "C"
			__aParam[DEF_OPERDES] := AScan(aItensOD, {|x| AllTrim(x) == AllTrim(xOperDes)})
		Else
			__aParam[DEF_OPERDES] := xOperDes
		EndIf

		// Do cliente so confere o cadastro (SA1): existencia na origem;
		// existencia e nao bloqueado no destino - o Cliente Destino pode ser
		// qualquer cliente ativo (inclusive sem nenhum titulo na filial, no
		// Gerar Adiantamento). Depois confere se ha titulos para processar:
		// credito em aberto na origem e, na Baixa de NF, titulo de NF em
		// aberto no destino.
		lRet := VldCadCli(__aParam[DEF_CLIORI], __aParam[DEF_LOJORI], "origem") .And. ;
				VldCadCli(__aParam[DEF_CLIDES], __aParam[DEF_LOJDES], "destino", .T.) .And. ;
				TemTitulo("ORI") .And. (__aParam[DEF_OPERDES] <> FS_OP_BAIXANF .Or. TemTitulo("DES"))
	
	End

Return lRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fAdvFilter
Filtros Avancados da Rotina FINA740
@type 	Function Static
@author Plinio Ribeiro
@since 	04/12/2026
/*/
Static Function fAdvFilter()

	Local aMV_PAR 	As Array
	Local cMV_PAR	As Character
	Local nMV_PAR	As Numeric

	aMV_PAR	:= {}
	For nMV_PAR := 1 To 60
		cMV_PAR	:= "MV_PAR"+StrZero(nMV_PAR,2)
		If Type(cMV_PAR) <> "U"
			aAdd(aMV_PAR,&(cMV_PAR))
		EndIf
	Next

	cAdvFilter := StrTran(StrTran(U_F740FILB(),"1=1"),CRLF)

	For nMV_PAR := 1 To Len(aMV_PAR)
		cMV_PAR	:= "MV_PAR"+StrZero(nMV_PAR,2)
		&(cMV_PAR) := aMV_PAR[nMV_PAR]
	Next

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} VldCadCli
Confere se o Cliente/Loja informado existe no cadastro de Clientes (SA1) e,
quando lChkBlq, se nao esta bloqueado (A1_MSBLQL). Nao exige titulo na
filial (ver TemTitulo), permitindo transferir para qualquer cliente
cadastrado. O bloqueio so e conferido no destino: cliente bloqueado nao
recebe credito/Adiantamento, mas pode ter os creditos transferidos (origem).
@type Function Static
@param cCli, character, codigo do cliente (A1_COD)
@param cLoja, character, codigo da loja (A1_LOJA)
@param cPapel, character, "origem" ou "destino" - so para o texto da
        mensagem de erro
@param lChkBlq, logical, .T. = recusa cliente bloqueado (padrao .F.)
@author Odair Junior
@since 09/2026
@return logical, lOk, .T. se o cliente/loja existe no cadastro (e, quando
lChkBlq, nao esta bloqueado)
/*/
//-----------------------------------------------------------------------------
Static Function VldCadCli(cCli as Character, cLoja as Character, cPapel as Character, lChkBlq as Logical) as Logical
	Local aBindParam as Array
	Local cAliasCC   as Character
	Local cQuery     as Character
	Local lBloq      as Logical
	Local lOk        as Logical

	Default lChkBlq := .F.

	cCli	:= PadR(cCli ,GetSX3Cache("A1_COD" ,"X3_TAMANHO"))
	cLoja	:= PadR(cLoja,GetSX3Cache("A1_LOJA","X3_TAMANHO"))

	cQuery	:= "SELECT A1_COD, A1_MSBLQL FROM " + RetSqlName("SA1") + " "
	cQuery	+= "WHERE A1_FILIAL = ? AND A1_COD = ? AND A1_LOJA = ? AND D_E_L_E_T_ = ? "
	cQuery	:= ChangeQuery(cQuery)

	// os parametros DEVEM ser enviados na mesma ordem em que aparecem na query.
	// string vazia pode nao ser bindada pelo driver Oracle e estourar
	// ORA-01008 (not all variables bound) - por isso vai " " no lugar de "".
	aBindParam := { FWxFilial("SA1"), cCli, cLoja, ' ' }

	cAliasCC := MPSysOpenQuery(cQuery,,,,aBindParam)

	lOk   := !(cAliasCC)->(Eof())
	lBloq := lOk .And. lChkBlq .And. (cAliasCC)->A1_MSBLQL == "1"
	(cAliasCC)->(DbCloseArea())

	If !lOk
		FWAlertWarning("Cliente " + AllTrim(cCli) + "/" + AllTrim(cLoja) + " (" + cPapel + ") nao encontrado no cadastro de Clientes (SA1)." + CRLF + ;
			"Use a lupa (F3) para escolher um cliente/loja valido.", "ATENÇÃO")
	ElseIf lBloq
		lOk := .F.
		FWAlertWarning("Cliente " + AllTrim(cCli) + "/" + AllTrim(cLoja) + " (" + cPapel + ") esta bloqueado no cadastro de Clientes (SA1) e nao pode receber a transferencia." + CRLF + ;
			"Informe outro cliente/loja de destino, ou procure a area responsavel pelo cadastro.", "ATENÇÃO")
	EndIf

Return lOk

//-----------------------------------------------------------------------------
/*/{Protheus.doc} TemTitulo
Confere, ainda na tela de filtros, se ha titulos para processar: creditos
NCC/RA em aberto do Cliente/Loja Origem (ORI) ou titulos de NF em aberto do
Cliente/Loja Destino (DES), na filial corrente. Usa o mesmo filtro da carga
das grids (MontaQry), so contando os registros. Substitui a antiga
VldCliFil, que exigia que o cliente ja tivesse algum titulo na filial e
impedia transferir para um cliente novo (ex.: Adiantamento para outro
cliente sem historico na filial).
@type Function Static
@param cOpt, character, "ORI" ou "DES"
@author Odair Junior
@since 09/2026
@return logical, lOk, .T. se existe ao menos um titulo a processar
/*/
//-----------------------------------------------------------------------------
Static Function TemTitulo(cOpt as Character) as Logical
	Local aBindParam as Array
	Local cAliasTT   as Character
	Local cQuery     as Character
	Local lOk        as Logical

	aBindParam := {}
	cQuery     := MontaQry(cOpt, @aBindParam, .T.)

	cAliasTT := MPSysOpenQuery(cQuery,,,,aBindParam)

	lOk := !(cAliasTT)->(Eof()) .And. (cAliasTT)->QTD > 0
	(cAliasTT)->(DbCloseArea())

	If !lOk
		If cOpt == "ORI"
			FWAlertWarning("Nenhum credito de origem (NCC/RA) em aberto foi encontrado para o Cliente " + AllTrim(__aParam[DEF_CLIORI]) + "/" + AllTrim(__aParam[DEF_LOJORI]) + ;
				" (origem), no tipo e periodo informados, na filial corrente." + CRLF + ;
				"Verifique os dados informados e tente novamente.", "ATENÇÃO")
		Else
			FWAlertWarning("Nenhum titulo de NF em aberto foi encontrado para o Cliente " + AllTrim(__aParam[DEF_CLIDES]) + "/" + AllTrim(__aParam[DEF_LOJDES]) + ;
				" (destino) na filial corrente, para compensacao." + CRLF + ;
				"Verifique os dados informados, ou use a operacao Gerar Titulo NCC.", "ATENÇÃO")
		EndIf
	EndIf

Return lOk

//-----------------------------------------------------------------------------
/*/{Protheus.doc} VldNaturez
Confere se a Natureza de Credito informada existe no cadastro (SED) da
filial corrente.
@type Function Static
@param cNat, character, codigo da natureza de credito (SED)
@author Odair Junior
@since 09/2026
@history 07/10/2026	,Plinio Ribeiro	,Ajustes parametro FS_NATURCR
@return logical, lOk, .T. se a natureza existe e nao esta vazia
/*/
//-----------------------------------------------------------------------------
Static Function VldNaturez(cNat as character) as Logical
	Local aBindParam as Array
	Local cAliasNat  as Character
	Local cQuery     as Character
	Local lOk        as Logical

	If Empty(AllTrim(cNat))
		FWAlertWarning("Natureza de Credito nao preenchida no parametro 'FS_NATURCR'", "ATENÇÃO")
		Return .F.
	EndIf

	cNat	:= PadR(cNat,GetSX3Cache("ED_CODIGO","X3_TAMANHO"))

	cQuery	:= "SELECT ED_CODIGO, ED_XTIPO FROM " + RetSqlName("SED") + " "
	cQuery	+= "WHERE ED_FILIAL = ? AND ED_CODIGO = ? AND D_E_L_E_T_ = ? "
	cQuery	:= ChangeQuery(cQuery)

	// os parametros DEVEM ser enviados na mesma ordem em que aparecem na query.
	aBindParam := { FWxFilial("SED"), cNat, ' ' }

	cAliasNat := MPSysOpenQuery(cQuery,,,,aBindParam)

	lOk := !(cAliasNat)->(Eof())

	If !lOk
		FWAlertWarning("Natureza de Credito '" + AllTrim(cNat) + "' nao encontrada no parametro 'FS_NATURCR'", "ATENÇÃO")
	EndIf

	If lOk .And. Empty((cAliasNat)->ED_XTIPO)
		lOk := .F.
		FWAlertWarning("Tipo de documento Caoa não associado à Natureza de Credito '" + AllTrim(cNat) + "'" + CRLF + ;
			"Verifique o cadastro do cadastro (SED).", "ATENÇÃO")
	Endif
		
	(cAliasNat)->(DbCloseArea())

Return lOk

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fMontaTela
Monta a tela principal: grid de creditos de origem, grid de titulos de
destino (Baixa de NF), aba Historico, campo de historico expandido e painel
de resumo (Subtotal Origem, Subtotal Destino, Diferenca).
@type Function Static
@author Odair Junior
@since 08/2026
@return object, oDlgTrf, tela montada
/*/
//-----------------------------------------------------------------------------
Static Function fMontaTela()
	Local aArea     	as Array
	Local aSize 		as Array
	Local aColDes   	as Array
	Local aColOri   	as Array
	Local aFolders  	as Array

	Local bResizeOrig	as CodeBlock	// handler de resize original do FWLayer - encadeado, nao substituido

	Local oFWLayer		as Object
	Local oFolder		as Object
	Local oFontGrid 	as Object
	Local oFontSubN		as Object

	Private cAliasOri	:= GetNextAlias()
	Private cAliasDes	:= GetNextAlias()
	Private cAliasHist	:= GetNextAlias()
	Private cHistExt	:= ""

	Private nRecHistAnt	:= 0
	Private nQtOrigem	:= 0
	Private nVlOrigem	:= 0
	Private nQtDestino	:= 0
	Private nVlDestino	:= 0
	Private nVlDifer	:= 0
	Private nEscDown 	:= 0  // pixels reais por unidade logica do @...SAY/GET (capturado na 1a AjustaDown)

	Private oDlgTrf		as Object
	Private oMarkOri	as Object
	Private oMarkDes	as Object
	Private oBrowHis	as Object

	Private oPanelUp	as Object
	Private oPanelMid	as Object
	Private oPanelDown	as Object

	Private oSayHist	as Object
	Private oSayOri		as Object
	Private oSayDes		as Object
	Private oSayDif		as Object

	Private oMemoHist	as Object
	Private oGVlOri		as Object
	Private oGVlDes		as Object
	Private oGVlDif		as Object

	Private oTempDes	as Object
	Private oTempHist	as Object
	Private oTempOri	as Object

	Private lOperBaixaNF := (__aParam[DEF_OPERDES] == 2)

	aArea     	:= FWGetArea()
	aSize 		:= FWGetDialogSize(oMainWnd)
	oFontGrid 	:= TFont():New("Tahoma",,-14)
	oFontSubN	:= TFont():New("Tahoma", , -12, , .T.)
	aFolders  	:= If(lOperBaixaNF, {"Creditos Origem (NCC/RA)", "Titulos NF Destino", "Historico"}, {"Creditos Origem (NCC/RA)", "Historico"})

	oTempOri:=FWTemporaryTable():New(cAliasOri)
	oTempOri:SetFields(SetFields("ORI"))
	oTempOri:Create()

	If lOperBaixaNF
		oTempDes:=FWTemporaryTable():New(cAliasDes)
		oTempDes:SetFields(SetFields("DES"))
		oTempDes:Create()
	EndIf

	oTempHist:=FWTemporaryTable():New(cAliasHist)
	oTempHist:SetFields(SetFldsH())
	oTempHist:Create()

	oMarkOri:=FWMarkBrowse():New()
	oMarkOri:SetAlias(cAliasOri)
	oMarkOri:SetIgnoreARotina(.T.)
	oMarkOri:SetMenuDef("MenuDef")

	If lOperBaixaNF
		oMarkDes:=FWMarkBrowse():New()
		oMarkDes:SetAlias(cAliasDes)
		oMarkDes:SetIgnoreARotina(.T.)
		oMarkDes:SetMenuDef("MenuDef")
	EndIf

	oBrowHis:=FWMBrowse():New()
	oBrowHis:SetAlias(cAliasHist)
	oBrowHis:SetIgnoreARotina(.T.)
	oBrowHis:SetMenuDef("MenuDef")

	aRotina := {}

	oDlgTrf := MSDialog():New(aSize[1], aSize[2], aSize[3], aSize[4], "F0123001 - Transferencia de Creditos", , , , nOr(WS_VISIBLE, WS_POPUP), , , , , .T., , , , .F.)

	oFWLayer:=FWLayer():New()
	oFWLayer:Init(oDlgTrf, .F., .T.)
	oFWLayer:AddLine("UP"  , 09, .T.)
	oFWLayer:AddLine("MID" , 70, .T.)
	oFWLayer:AddLine("DOWN", 21, .T.)

	oPanelUp   := oFWLayer:GetlinePanel("UP")
	oPanelMid  := oFWLayer:GetlinePanel("MID")
	oPanelDown := oFWLayer:GetlinePanel("DOWN")

	TButton():New(005, 005, "Processar operação",oPanelUp	,{|| ProcOper()}	, 80, 20, , , .F., .T., .F., , .F., , , .F.)
	TButton():New(005, 090, "Cancelar"			,oPanelUp	,{|| oDlgTrf:End()}	, 80, 20, , , .F., .T., .F., , .F., , , .F.)

	oFolder:=TFolder():New(0, 0, aFolders, , oPanelMid, , , , .T.)
	oFolder:Align := CONTROL_ALIGN_ALLCLIENT
	oFolder:bSetOption := {|nFolder|AtuGridH(nFolder,oFolder)}

	// --- Painel inferior: Historico a esquerda; Subtotais/Diferenca a direita ---
	// Posicoes/tamanhos sao proporcionais ao painel (AjustaDown), recalculados
	// na abertura e a cada redimensionamento (troca de monitor/resolucao).
	@ 005, 010 SAY oSayHist PROMPT "Motivo da Transferencia :" 	SIZE 200, 010 	PIXEL OF oPanelDown	FONT oFontSubN
	@ 017, 010 GET oMemoHist VAR cHistExt MEMO 					SIZE 480, 055 	PIXEL OF oPanelDown

	@ 005, 500 SAY oSayOri PROMPT "Subtotal Origem:"  			SIZE 150, 010 	PIXEL OF oPanelDown	FONT oFontSubN
	@ 017, 500 MSGET oGVlOri VAR nVlOrigem  PICTURE cPicVlr 	SIZE 150, 012 	PIXEL OF oPanelDown	WHEN .F.

	If lOperBaixaNF

		@ 033, 500 SAY oSayDes PROMPT "Subtotal Destino:" 		SIZE 150, 010 	PIXEL OF oPanelDown	FONT oFontSubN
		@ 045, 500 MSGET oGVlDes VAR nVlDestino PICTURE cPicVlr SIZE 150, 012 	PIXEL OF oPanelDown	WHEN .F.

		@ 005, 700 SAY oSayDif PROMPT "Diferenca:"        		SIZE 150, 010 	PIXEL OF oPanelDown	FONT oFontSubN 
		@ 017, 700 MSGET oGVlDif VAR nVlDifer   PICTURE cPicVlr SIZE 150, 012	PIXEL OF oPanelDown	WHEN .F.

	EndIf

	bResizeOrig := oDlgTrf:bResized

	oDlgTrf:bResized := {||RecalcResize(bResizeOrig)}

	AjustaDown()

	Processa({|| PopulaOri()}, "Selecionando creditos NCC/RA de origem...")

	// Trava: sem nenhum credito de origem (NCC/RA) em aberto para o Cliente/
	// Loja/periodo informados nao ha o que transferir - avisa e aborta antes
	// de montar/abrir a tela (evita o usuario chegar ate o botao "Processar"
	// so pra descobrir, la na frente, que nao tinha nada pra selecionar).
	// Ja e conferido na tela de filtros (TemTitulo); aqui fica como seguranca
	// caso o credito seja consumido entre o filtro e a abertura da tela.
	If (cAliasOri)->(Eof())
		FWAlertWarning("Nenhum credito de origem (NCC/RA) em aberto foi encontrado para o Cliente/Loja e periodo informados." + CRLF + ;
			"Verifique os dados informados e tente novamente.", "ATENÇÃO")
		oTempOri:Delete()
		If lOperBaixaNF
			oTempDes:Delete()
		EndIf
		oTempHist:Delete()
		FWRestArea(aArea)
		Return
	EndIf

	If lOperBaixaNF
		Processa({|| PopulaDes()}, "Selecionando titulos de NF do destino...")
	EndIf

	aColOri := CriaCols("ORI")
	oMarkOri:DisableFilter()
	oMarkOri:DisableConfig()
	oMarkOri:DisableSeek()
	oMarkOri:SetCustomMarkRec({|| DBLCLICK(oMarkOri, "ORI")})
	oMarkOri:DisableReport()
	oMarkOri:DisableSaveConfig()
	oMarkOri:SetFontBrowse(oFontGrid)
	oMarkOri:SetFieldMark("OK")
	oMarkOri:SetTemporary(.T.)
	oMarkOri:SetColumns(aColOri)
	oMarkOri:SetOwner(oFolder:aDialogs[1])
	oMarkOri:Activate()

	If lOperBaixaNF
		aColDes := CriaCols("DES")
		oMarkDes:DisableFilter()
		oMarkDes:DisableConfig()
		oMarkDes:DisableSeek()
		oMarkDes:SetCustomMarkRec({|| DBLCLICK(oMarkDes, "DES")})
		oMarkDes:DisableReport()
		oMarkDes:DisableSaveConfig()
		oMarkDes:SetFontBrowse(oFontGrid)
		oMarkDes:SetFieldMark("OK")
		oMarkDes:SetTemporary(.T.)
		oMarkDes:SetColumns(aColDes)
		oMarkDes:SetOwner(oFolder:aDialogs[2])
		oMarkDes:Activate()
	EndIf

	// --- Aba "Historico": duplo clique abre a movimentacao SE5 (AxVisual)
	oBrowHis:DisableFilter()
	oBrowHis:DisableConfig()
	oBrowHis:DisableSeek()
    oBrowHis:DisableReport()
    oBrowHis:DisableDetails()
	oBrowHis:DisableSaveConfig()
	oBrowHis:SetFontBrowse(oFontGrid)
	oBrowHis:SetTemporary(.T.)
	oBrowHis:SetColumns(CriaColH())
	oBrowHis:SetOwner(oFolder:aDialogs[If(lOperBaixaNF, 3, 2)])
    oBrowHis:bLDblClick := {||DblClkHi(cAliasHist)}
	oBrowHis:Activate()

	ACTIVATE MSDIALOG oDlgTrf CENTERED

	oTempOri:Delete()
	oMarkOri:DeActivate()
	If lOperBaixaNF
		oTempDes:Delete()
		oMarkDes:DeActivate()
	EndIf

	oTempHist:Delete()
	oBrowHis:DeActivate()

	FWRestArea(aArea)
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} RecalcResize
Chamada via oDlgTrf:bResized sempre que a janela e redimensionada (inclusive
ao arrastar a tela para um monitor de resolucao diferente). Chama primeiro o
handler original do FWLayer (bOrig) e depois reposiciona o painel inferior.
Tudo em Begin Sequence/Recover - se algum metodo nao existir nesta versao do
framework, so pula o ajuste em vez de travar a tela.
@type Function Static
@param bOrig, codeblock ou Nil, handler de resize original (do FWLayer)
@author Odair Junior
@since 09/2026
/*/
//-----------------------------------------------------------------------------
Static Function RecalcResize(bOrig as CodeBlock)

    If bOrig <> Nil
        Begin Sequence
            Eval(bOrig)
        Recover
        End Sequence
    EndIf

    AjustaDown()

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} AjustaDown
Posiciona/dimensiona Historico (esquerda) e Subtotal Origem/Destino/Diferenca
(direita) proporcionalmente ao tamanho atual de oPanelDown, mantendo o layout
de duas linhas (Origem+Diferenca em cima, Destino embaixo).
@type Function Static
@author Odair Junior
@since 09/2026
/*/
//-----------------------------------------------------------------------------
Static Function AjustaDown()
	Local nW    as Numeric
	Local nH    as Numeric
	Local nMemoW as Numeric
	Local nX1   as Numeric
	Local nX2   as Numeric
	Local nColW as Numeric

	Begin Sequence

		If oPanelDown == Nil
			Break
		EndIf

		nW := oPanelDown:nWidth
		nH := oPanelDown:nHeight
		If nW < 200 .Or. nH < 40
			Break
		EndIf

		// Move() trabalha em pixels reais, enquanto o @...SAY/GET usa coordenadas
		// logicas (escala DPI). Na 1a chamada (controles ainda no tamanho original,
		// 480 logicos) descobre o fator de escala e reaproveita nas seguintes.
		If nEscDown == 0
			nEscDown := oMemoHist:nWidth / 480
			If nEscDown < 1 .Or. nEscDown > 4
				nEscDown := 1
			EndIf
		EndIf

		nMemoW := Int(nW * 0.55)
		nX1    := nMemoW + Int(20 * nEscDown)
		nColW  := Int((nW - nX1 - Int(30 * nEscDown)) / 2)
		nX2    := nX1 + nColW + Int(15 * nEscDown)

		oSayHist:Move(Int(05 * nEscDown), Int(10 * nEscDown), nMemoW, Int(10 * nEscDown))
		oMemoHist:Move(Int(18 * nEscDown), Int(10 * nEscDown), nMemoW, Max(Int(30 * nEscDown), nH - Int(25 * nEscDown)))

		oSayOri:Move(Int(05 * nEscDown), nX1, nColW, Int(10 * nEscDown))
		oGVlOri:Move(Int(17 * nEscDown), nX1, nColW, Int(13 * nEscDown))

		If Type("oSayDes") == "O"
			oSayDes:Move(Int(38 * nEscDown), nX1, nColW, Int(10 * nEscDown))
			oGVlDes:Move(Int(50 * nEscDown), nX1, nColW, Int(13 * nEscDown))
		EndIf

		If Type("oSayDif") == "O"
			oSayDif:Move(Int(05 * nEscDown), nX2, nColW, Int(10 * nEscDown))
			oGVlDif:Move(Int(17 * nEscDown), nX2, nColW, Int(13 * nEscDown))
		EndIf

		oPanelDown:Refresh()

	Recover
	
	End Sequence

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} AtuGridH
Chamada ao clicar na ultima aba (Historico) 
Seleciona os movimentos bancarios do Titulo Origem posicionado
@type Function Static
@author Odair Junior
@since 09/2026
@history 13/10/2026	,Plinio Ribeiro	,MIT031
/*/
//-----------------------------------------------------------------------------
Static Function AtuGridH(nFolder,oFolder)

	Local aDados    as Array
	Local nI        as Numeric

	If nFolder <> Len(oFolder:aPrompts) .Or. (cAliasOri)->(Eof())
		Return
	EndIf

	If nRecHistAnt <> (cAliasOri)->RECSE1
		nRecHistAnt := (cAliasOri)->RECSE1

		aDados := ListaHistB((cAliasOri)->E1_PREFIXO, (cAliasOri)->E1_NUM, (cAliasOri)->E1_PARCELA, (cAliasOri)->E1_TIPO)

		TCSQLExec("DELETE FROM " + oTempHist:GetRealName() + " WHERE D_E_L_E_T_ = ' ' ")

		For nI := 1 To Len(aDados)
			RecLock(cAliasHist, .T.)
			(cAliasHist)->OK         := ""
			(cAliasHist)->E1_CLIENTE := aDados[nI][01]
			(cAliasHist)->E1_LOJA    := aDados[nI][02]
			(cAliasHist)->E1_PREFIXO := aDados[nI][03]
			(cAliasHist)->E1_TIPO    := aDados[nI][04]
			(cAliasHist)->E1_PARCELA := aDados[nI][05]
			(cAliasHist)->E1_NUM     := aDados[nI][06]
			(cAliasHist)->E5_VALOR   := aDados[nI][07]
			(cAliasHist)->E5_DATA    := aDados[nI][08]
			(cAliasHist)->E5_HISTOR  := aDados[nI][09]
			(cAliasHist)->E5_XCHTRF  := aDados[nI][10]
			(cAliasHist)->RECSE5     := aDados[nI][11]
			(cAliasHist)->(MsUnLock())
		Next nI

		(cAliasHist)->(DbGoTop())

		If oBrowHis != Nil 
			oBrowHis:Refresh(.T.)
		EndIf

	EndIf
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} DblClkHi
Duplo clique numa linha da aba "Historico": abre a movimentacao (baixa) SE5
correspondente para visualizacao, somente leitura (AxVisual).
@type Function Static
@author Odair Junior
@since 09/2026
/*/
//-----------------------------------------------------------------------------
Static Function DblClkHi(cAlias)
	Local aArea as Array

	Private cCadastro := "Movimentacao (Baixa)" // AxVisual (MATXATU) exige esta Private

	If !(cAlias)->(Used()) .Or. (cAlias)->(Eof()) .Or. Empty((cAlias)->RECSE5)
		Return
	EndIf

	aArea := SE5->(FWGetArea())
	DbSelectArea("SE5")
	SE5->(DbGoTo((cAlias)->RECSE5))
	AxVisual("SE5", SE5->(RecNo()), 2)
	SE5->(FWRestArea(aArea))

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} MenuDef
Menu de acoes do FWMarkBrowse (vazio - marcacao/edicao e via duplo clique).
@type Function Static
@author Odair Junior
@since 09/2026
@return array, aRotina, vazio (sem opcoes de menu adicionais)
/*/
//-----------------------------------------------------------------------------
Static Function MenuDef() as Array
	Local aRotina as Array
	aRotina := {}
Return aRotina

//-----------------------------------------------------------------------------
/*/{Protheus.doc} PopulaOri
Consulta os creditos NCC/RA em aberto do Cliente/Loja de Origem, na filial
corrente, aplicando o filtro de Tipo e periodo de Emissao.
@type Function Static
@author Odair Junior
@since 08/2026
/*/
//-----------------------------------------------------------------------------
Static Function PopulaOri()
	Local aBindParam as Array
	Local cQuery     as Character

	aBindParam := {}
	cQuery     := MontaQry("ORI", @aBindParam)

	// carga em massa (INSERT INTO ... SELECT) no lugar do loop linha a linha com RecLock.
	LoadTemp(SetFields("ORI"), oTempOri:GetRealName(), cQuery, aBindParam, .T.,oTempOri:GetAlias())

	(cAliasOri)->(DbGoTop())
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} PopulaDes
Consulta os titulos de Nota Fiscal em aberto do Cliente/Loja de Destino, na
filial corrente, disponiveis para compensacao com o credito transferido.
@type Function Static
@author Odair Junior
@since 08/2026
/*/
//-----------------------------------------------------------------------------
Static Function PopulaDes()
	Local aBindParam as Array
	Local cQuery     as Character

	aBindParam := {}
	cQuery     := MontaQry("DES", @aBindParam)

	// carga em massa (INSERT INTO ... SELECT) no lugar do loop linha a linha com RecLock.
	LoadTemp(SetFields("DES"), oTempDes:GetRealName(), cQuery, aBindParam, .T., oTempDes:GetAlias())

	(cAliasDes)->(DbGoTop())
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} MontaQry
Monta a consulta (com binds "?") dos titulos em aberto na filial corrente:
creditos NCC/RA do Cliente/Loja Origem, com filtro de Tipo e periodo de
Emissao (ORI), ou titulos de NF do Cliente/Loja Destino (DES). Unica fonte
do filtro, usada tanto na carga das grids (PopulaOri/PopulaDes) quanto na
checagem da tela de filtros (TemTitulo), para os dois nunca divergirem.
@type Function Static
@param cOpt, character, "ORI" ou "DES"
@param aBindParam, array, por referencia - recebe os valores dos binds, na
        mesma ordem dos "?" da query
@param lConta, logical, .T. = SELECT COUNT(*) QTD (so checagem de
        existencia); .F. (padrao) = colunas de SetFields(cOpt), para o LoadTemp
@author Odair Junior
@since 09/2026
@history 14/10/2026	,Plinio Ribeiro	,MIT031
@return character, cQuery, consulta pronta (ja com ChangeQuery)
/*/
//-----------------------------------------------------------------------------
Static Function MontaQry(cOpt as Character, aBindParam as Array, lConta as Logical) as Character

	Local cQuery    as Character
	Local cCNPJ		as Character

	Default lConta := .F.

	cCNPJ := ""

	aBindParam := { xFilial("SA1"), ' ', xFilial("SE1") }
	If cOpt == "ORI"
		aAdd(aBindParam, DToS(__aParam[DEF_EMIDE]))
		aAdd(aBindParam, DToS(__aParam[DEF_EMIATE]))
		SA1->(DbSetOrder(1))
		If SA1->(DbSeek(xFilial("SA1")+__aParam[DEF_CLIORI]+__aParam[DEF_LOJORI])) .And. SA1->A1_PESSOA == "J"
			cCNPJ := AllTrim(SA1->A1_CGC)
		EndIf 
	EndIf
	aAdd(aBindParam, Space(GetSx3Cache("E1_NUMBOR","X3_TAMANHO")))
	aAdd(aBindParam, ' ')

	If lConta
		cQuery := "SELECT COUNT(*) QTD " + CRLF
	Else
		// SELECT ja monta as colunas na mesma ordem/nomes de SetFields(cOpt),
		// para o INSERT INTO...SELECT do LoadTemp (OK e E1_SALDO2 sao literais,
		// nao vem da SE1/SA1).
		cQuery := "SELECT " + CRLF
		cQuery += "  '' AS OK, SE1.E1_FILIAL AS E1_FILIAL, SE1.E1_PREFIXO AS E1_PREFIXO, SE1.E1_NUM AS E1_NUM, " + CRLF
		cQuery += "  SE1.E1_TIPO AS E1_TIPO, SE1.E1_CLIENTE AS E1_CLIENTE, SE1.E1_LOJA AS E1_LOJA, SE1.E1_PARCELA AS E1_PARCELA, " + CRLF
		cQuery += "  SE1.E1_XCODRAZ, SA1.A1_NOME AS E1_XNOME, SE1.E1_EMISSAO AS E1_EMISSAO, SE1.E1_VENCTO AS E1_VENCTO, " + CRLF
		cQuery += "  SE1.E1_VALOR AS E1_VALOR, SE1.E1_SALDO AS E1_SALDO, 0 AS E1_SALDO2, SE1.R_E_C_N_O_ AS RECSE1 " + CRLF
	EndIf
	cQuery += "FROM " + RetSqlName("SE1") + " SE1 " + CRLF
	cQuery += "INNER JOIN " + RetSqlName("SA1") + " SA1 ON SA1.A1_FILIAL = ? " + CRLF
	cQuery += "  AND SA1.A1_COD = SE1.E1_CLIENTE AND SA1.A1_LOJA = SE1.E1_LOJA AND SA1.D_E_L_E_T_ = ? " + CRLF
	cQuery += "WHERE SE1.E1_FILIAL = ? " + CRLF

	If !Empty(cCNPJ)
		cQuery += "  AND SA1.A1_CGC LIKE '" + Left(AllTrim(cCNPJ),8) + "%' " + CRLF
	ElseIf cOpt == "ORI"
		cQuery += "  AND SE1.E1_CLIENTE = '" + __aParam[DEF_CLIORI] + "' AND SE1.E1_LOJA = '" + __aParam[DEF_LOJORI] + "' " + CRLF
	Else
		cQuery += "  AND SE1.E1_CLIENTE = '" + __aParam[DEF_CLIDES] + "' AND SE1.E1_LOJA = '" + __aParam[DEF_LOJDES] + "' " + CRLF
	EndIf

	If cOpt == "ORI"
		If __aParam[DEF_TPCRED] == 2
			cQuery += "  AND SE1.E1_TIPO = '" + FS_TIPO_NCC + "' "
		ElseIf __aParam[DEF_TPCRED] == 3
			cQuery += "  AND SE1.E1_TIPO = '" + FS_TIPO_RA + "' "
		Else
			cQuery += "  AND SE1.E1_TIPO IN ('" + FS_TIPO_NCC + "','" + FS_TIPO_RA + "') "
		EndIf
		cQuery += "  AND SE1.E1_EMISSAO BETWEEN ? AND ? " + CRLF
	Else
		cQuery += "  AND SE1.E1_TIPO NOT IN ('" + FS_TIPO_NCC + "','" + FS_TIPO_RA + "') "
	EndIf

	cQuery += "  AND SE1.E1_SALDO   > 0 " + CRLF
	cQuery += "  AND SE1.E1_NUMBOR  = ? " + CRLF // exclui titulo ja em bordero (nao disponivel para transferencia/compensacao)
	cQuery += "  AND SE1.D_E_L_E_T_ = ? " + CRLF

	If cOpt == "ORI"
		cQuery += cAdvFilter
	EndIf

	cQuery += " ORDER BY SE1.E1_FILIAL, SE1.E1_PREFIXO, SE1.E1_NUM, SE1.E1_PARCELA, SE1.E1_TIPO "
	
	cQuery := ChangeQuery(cQuery)

Return cQuery

//-----------------------------------------------------------------------------
/*/{Protheus.doc} SetFields
Estrutura de campos das tabelas temporarias de Origem (ORI) e Destino (DES).
@type Function Static
@param cOpt, character, "ORI" ou "DES" - indica para qual grid montar a
        estrutura
@author Odair Junior
@since 08/2026
@return array, aRet, estrutura de campos (aStruct) para o FWTemporaryTable
de Origem/Destino
/*/
//-----------------------------------------------------------------------------
Static Function SetFields(cOpt as character) as Array
	Local aRet as Array
	aRet := {}

	aAdd(aRet, {"OK"        , "C", 2, 0})
	aAdd(aRet, {"E1_FILIAL" , "C", GetSx3Cache("E1_FILIAL" ,"X3_TAMANHO"), 0})
	aAdd(aRet, {"E1_PREFIXO", "C", GetSx3Cache("E1_PREFIXO","X3_TAMANHO"), 0})
	aAdd(aRet, {"E1_NUM"    , "C", GetSx3Cache("E1_NUM"    ,"X3_TAMANHO"), 0})
	aAdd(aRet, {"E1_TIPO"   , "C", GetSx3Cache("E1_TIPO"   ,"X3_TAMANHO"), 0})
	aAdd(aRet, {"E1_CLIENTE", "C", GetSx3Cache("E1_CLIENTE","X3_TAMANHO"), 0})
	aAdd(aRet, {"E1_LOJA"   , "C", GetSx3Cache("E1_LOJA"   ,"X3_TAMANHO"), 0})
	aAdd(aRet, {"E1_PARCELA", "C", GetSx3Cache("E1_PARCELA","X3_TAMANHO"), 0})
	aAdd(aRet, {"E1_XCODRAZ", "C", GetSx3Cache("E1_XCODRAZ","X3_TAMANHO"), 0})
	aAdd(aRet, {"E1_XNOME"  , "C", GetSx3Cache("A1_NOME"   ,"X3_TAMANHO"), 0})
	aAdd(aRet, {"E1_EMISSAO", "D", GetSx3Cache("E1_EMISSAO","X3_TAMANHO"), 0})
	aAdd(aRet, {"E1_VENCTO" , "D", GetSx3Cache("E1_VENCTO" ,"X3_TAMANHO"), 0})
	aAdd(aRet, {"E1_VALOR"  , "N", GetSx3Cache("E1_VALOR"  ,"X3_TAMANHO"), 2})
	aAdd(aRet, {"E1_SALDO"  , "N", GetSx3Cache("E1_SALDO"  ,"X3_TAMANHO"), 2})
	aAdd(aRet, {"E1_SALDO2" , "N", GetSx3Cache("E1_SALDO"  ,"X3_TAMANHO"), 2}) // valor definido pelo usuario (transferir/compensar)
	aAdd(aRet, {"RECSE1"    , "N", 15, 0})

Return aRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} SetFldsH
Estrutura da tabela temporaria (cAliasHist) do browse da aba "Historico".
@type Function Static
@author Odair Junior
@since 09/2026
@return array, aRet, estrutura de campos (aStruct) para o FWTemporaryTable
do historico
/*/
//-----------------------------------------------------------------------------
Static Function SetFldsH() as Array
	Local aRet as Array

	aRet := {}
	aAdd(aRet, {"OK"        , "C", 2, 0})
	aAdd(aRet, {"E1_CLIENTE", "C", GetSx3Cache("E1_CLIENTE","X3_TAMANHO"), 0})
	aAdd(aRet, {"E1_LOJA"   , "C", GetSx3Cache("E1_LOJA"   ,"X3_TAMANHO"), 0})
	aAdd(aRet, {"E1_PREFIXO", "C", GetSx3Cache("E1_PREFIXO","X3_TAMANHO"), 0})
	aAdd(aRet, {"E1_TIPO"   , "C", GetSx3Cache("E1_TIPO"   ,"X3_TAMANHO"), 0})
	aAdd(aRet, {"E1_PARCELA", "C", GetSx3Cache("E1_PARCELA","X3_TAMANHO"), 0})
	aAdd(aRet, {"E1_NUM"    , "C", GetSx3Cache("E1_NUM"    ,"X3_TAMANHO"), 0})
	aAdd(aRet, {"E5_VALOR"  , "N", GetSx3Cache("E5_VALOR"  ,"X3_TAMANHO"), 2})
	aAdd(aRet, {"E5_DATA"   , "D", GetSx3Cache("E5_DATA"   ,"X3_TAMANHO"), 0})
	aAdd(aRet, {"E5_HISTOR"	, "C", GetSx3Cache("E5_HISTOR" ,"X3_TAMANHO"), 0})
	aAdd(aRet, {"E5_XCHTRF"	, "C", GetSx3Cache("E5_XCHTRF" ,"X3_TAMANHO"), 0})
	aAdd(aRet, {"RECSE5"    , "N", 15, 0})

Return aRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} CriaCols
Monta as colunas exibidas no FWMarkBrowse de Origem (ORI) ou Destino (DES).
@type Function Static
@param cOpt, character, "ORI" ou "DES" - indica de qual grid montar as
        colunas
@author Odair Junior
@since 08/2026
@return array, aColunas, colunas (FWBrwColumn) do FWMarkBrowse de
Origem/Destino
/*/
//-----------------------------------------------------------------------------
Static Function CriaCols(cOpt as character) as Array
	Local aColunas as Array
	Local aEstrut  as Array
	Local cAliasUt as Character
	Local nAtual   as Numeric
	Local oColumn  as Object

	aColunas := {}
	aEstrut  := {}
	cAliasUt := If(cOpt == "ORI", cAliasOri, cAliasDes)

	aAdd(aEstrut, {"E1_FILIAL" , "Filial"      , "C", GetSx3Cache("E1_FILIAL" ,"X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"E1_PREFIXO", "Prefixo"     , "C", GetSx3Cache("E1_PREFIXO","X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"E1_NUM"    , "Numero"      , "C", GetSx3Cache("E1_NUM"    ,"X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"E1_TIPO"   , "Tipo"        , "C", GetSx3Cache("E1_TIPO"   ,"X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"E1_PARCELA", "Parcela"     , "C", GetSx3Cache("E1_PARCELA","X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"E1_XCODRAZ", "Razao Esp."  , "C", GetSx3Cache("E1_XCODRAZ","X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"E1_CLIENTE", "Cod.Cliente" , "C", GetSx3Cache("E1_CLIENTE","X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"E1_LOJA"   , "Loja"        , "C", GetSx3Cache("E1_LOJA"   ,"X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"E1_XNOME"  , "Nome Cliente", "C", GetSx3Cache("A1_NOME"   ,"X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"E1_EMISSAO", "Emissao"     , "D", GetSx3Cache("E1_EMISSAO","X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"E1_VENCTO" , "Vencimento"  , "D", GetSx3Cache("E1_VENCTO" ,"X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"E1_VALOR"  , "Valor Titulo", "N", GetSx3Cache("E1_VALOR"  ,"X3_TAMANHO"), 2, cPicVlr})
	aAdd(aEstrut, {"E1_SALDO"  , "Saldo"       , "N", GetSx3Cache("E1_SALDO"  ,"X3_TAMANHO"), 2, cPicVlr})
	aAdd(aEstrut, {"E1_SALDO2" , If(cOpt == "ORI", "Vlr.a Transferir", "Vlr.a Compensar"), "N", GetSx3Cache("E1_SALDO","X3_TAMANHO"), 2, cPicVlr})

	For nAtual := 1 To Len(aEstrut)
		oColumn := FWBrwColumn():New()
		oColumn:SetData(&("{|| " + cAliasUt + "->" + aEstrut[nAtual][1] + "}"))
		oColumn:SetTitle(aEstrut[nAtual][2])
		oColumn:SetType(aEstrut[nAtual][3])
		oColumn:SetSize(aEstrut[nAtual][4])
		oColumn:SetDecimal(aEstrut[nAtual][5])
		oColumn:SetPicture(aEstrut[nAtual][6])
		aAdd(aColunas, oColumn)
	Next

Return aColunas

//-----------------------------------------------------------------------------
/*/{Protheus.doc} CriaColH
Monta as colunas do browse da aba "Historico": Cliente, Loja, Prefixo,
Tipo, Parcela, Numero, Valor, Data.
@type Function Static
@author Odair Junior
@since 09/2026
@return array, aColunas, colunas (FWBrwColumn) do browse da aba Historico
/*/
//-----------------------------------------------------------------------------
Static Function CriaColH() as Array
	Local aColunas as Array
	Local aEstrut  as Array
	Local nAtual   as Numeric
	Local oColumn  as Object

	aColunas := {}
	aEstrut  := {}

	aAdd(aEstrut, {"E1_CLIENTE"	,"Cliente"	,"C", GetSx3Cache("E1_CLIENTE","X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"E1_LOJA"   	,"Loja"		,"C", GetSx3Cache("E1_LOJA"	  ,"X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"E1_PREFIXO"	,"Prefixo"	,"C", GetSx3Cache("E1_PREFIXO","X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"E1_TIPO"	,"Tipo"		,"C", GetSx3Cache("E1_TIPO"   ,"X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"E1_PARCELA"	,"Parcela"	,"C", GetSx3Cache("E1_PARCELA","X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"E1_NUM"		,"Numero"	,"C", GetSx3Cache("E1_NUM"    ,"X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"E5_VALOR"	,"Valor"	,"N", GetSx3Cache("E5_VALOR"  ,"X3_TAMANHO"), 2, cPicVlr})
	aAdd(aEstrut, {"E5_DATA"	,"Data"		,"D", GetSx3Cache("E5_DATA"   ,"X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"E5_HISTOR"	,"Historico","C", GetSx3Cache("E5_HISTOR" ,"X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"E5_XCHTRF"	,"Chave"	,"C", GetSx3Cache("E5_XCHTRF" ,"X3_TAMANHO"), 0, ""})

	For nAtual := 1 To Len(aEstrut)
		oColumn := FWBrwColumn():New()
		oColumn:SetData(&("{|| " + cAliasHist + "->" + aEstrut[nAtual][1] + "}"))
		oColumn:SetTitle(aEstrut[nAtual][2])
		oColumn:SetType(aEstrut[nAtual][3])
		oColumn:SetSize(aEstrut[nAtual][4])
		oColumn:SetDecimal(aEstrut[nAtual][5])
		oColumn:SetPicture(aEstrut[nAtual][6])
		aAdd(aColunas, oColumn)
	Next

Return aColunas

//-----------------------------------------------------------------------------
/*/{Protheus.doc} DBLCLICK
Duplo clique em uma linha do browse: marca/desmarca o registro e abre a
janela de edicao do valor a transferir/compensar. Atualiza os totalizadores
do painel de resumo.
@type Function Static
@param oMark, object, FWMarkBrowse da linha clicada (Origem ou Destino)
@param cTipo, character, "ORI" ou "DES" - indica qual grid disparou o clique
@author Odair Junior
@since 08/2026
@return logical, lOk, sempre .T. (retorno exigido pelo callback
SetCustomMarkRec do FWMarkBrowse)
/*/
//-----------------------------------------------------------------------------
Static Function DBLCLICK(oMark as object, cTipo as character) as Logical
	Local aArea    	as Array
	Local nSaldo   	as Numeric
	Local nTeto    	as Numeric
	Local nRestOri 	as Numeric
	Local nVlrDef  	as Numeric
	Local lWhen 	as Logical

	aArea    := (oMark:Alias())->(FWGetArea())
	nSaldo   := 0
	nTeto    := 0
	nRestOri := 0
	nVlrDef  := 0

	If !oMark:IsMark()

		nSaldo	:= (oMark:Alias())->E1_SALDO
		nTeto  	:= nSaldo
		lWhen	:= .T.

		If cTipo == "DES"
			lWhen 	:= AllTrim((oMark:Alias())->E1_XCODRAZ) <> "F"
			// O valor compensado no destino nunca pode ultrapassar o total de
			// credito de origem ja selecionado e ainda nao alocado a outro
			// titulo de destino.
			nRestOri := nVlOrigem - nVlDestino - If(lWhen, 0, nSaldo)
			If nRestOri < 0
				FWAlertWarning("Nao ha saldo de credito de origem disponivel para compensar." + CRLF + ;
					"Selecione (ou aumente) os creditos de origem antes de marcar titulos de destino.", "ATENÇÃO")
				FWRestArea(aArea)
				Return .T.
			EndIf
			If lWhen
				nTeto := Min(nSaldo, nRestOri)
			EndIf
		EndIf

		nVlrDef := DupClique(nSaldo, nTeto, cTipo, lWhen)

		If nVlrDef == 0
			FWRestArea(aArea)
			Return .T. // usuario cancelou
		EndIf

		// Chamado 001070: a coluna Saldo da grade acompanha o uso (saldo do
		// titulo menos o valor informado); volta ao saldo cheio ao desmarcar.
		RecLock(oMark:Alias(), .F.)
		(oMark:Alias())->OK			:= oMark:Mark()
		(oMark:Alias())->E1_SALDO2	:= nVlrDef
		(oMark:Alias())->E1_SALDO	:= Round(nSaldo - nVlrDef, 2)
		(oMark:Alias())->(MsUnLock())

		If cTipo == "ORI"
			nQtOrigem++
			nVlOrigem := Round(nVlOrigem + nVlrDef, 2)
		Else
			nQtDestino++
			nVlDestino := Round(nVlDestino + nVlrDef, 2)
		EndIf

	Else

		If cTipo == "ORI"
			nQtOrigem--
			nVlOrigem := Round(nVlOrigem - (oMark:Alias())->E1_SALDO2, 2)
		Else
			nQtDestino--
			nVlDestino := Round(nVlDestino - (oMark:Alias())->E1_SALDO2, 2)
		EndIf

		RecLock(oMark:Alias(), .F.)
		(oMark:Alias())->OK       := ""
		(oMark:Alias())->E1_SALDO  += (oMark:Alias())->E1_SALDO2 // Chamado 001070: devolve o saldo cheio
		(oMark:Alias())->E1_SALDO2 := 0
		(oMark:Alias())->(MsUnLock())

	EndIf

	nVlDifer := Round(nVlOrigem - If(lOperBaixaNF, nVlDestino, nVlOrigem), 2) // Chamado 001070: sem residuo de ponto flutuante

	If oMark <> Nil
		oMark:oBrowse:Refresh()
	EndIf

	If oGVlOri <> Nil
		oGVlOri:Refresh()
	EndIf

	If oGVlDes <> Nil
		oGVlDes:Refresh()
	EndIf

	If oGVlDif <> Nil
		oGVlDif:Refresh()
	EndIf

	If oPanelDown <> Nil
		oPanelDown:Refresh()
	EndIf

	FWRestArea(aArea)

Return .T.

//-----------------------------------------------------------------------------
/*/{Protheus.doc} DupClique
Janela auxiliar para informar o valor a transferir/compensar. O valor deve
ser maior que zero e nao pode exceder o teto informado (saldo do titulo,
ou o saldo de origem ainda disponivel quando este for menor - baixa
parcial quando o valor digitado for menor que o saldo do titulo).
@type Function Static
@param nValOrig, numeric, saldo do titulo posicionado
@param nTeto, numeric, valor maximo aceito (<= nValOrig)
@param cTipo, character, "ORI" ou "DES" (so para o texto das mensagens)
@author Odair Junior
@since 08/2026
@return numeric, nValor, valor informado pelo usuario, ou 0 se a janela
foi cancelada
/*/
//-----------------------------------------------------------------------------
Static Function DupClique(nValOrig as Numeric, nTeto as Numeric, cTipo as Character, lWhen as Logical) as Numeric

	Local oDlgVlr 	as Object
	Local oGetVlr 	as Object
	Local nValor  	as Numeric

	Default lWhen 	:= .T.

	Private lOK 	:= .F.

	//oDlgVlr := Nil
	//oGetVlr := Nil
	nValor  := Min(nValOrig, nTeto)

	DEFINE DIALOG oDlgVlr TITLE "Valor a Transferir/Compensar" FROM 0, 0 TO 170, 320 PIXEL

	@ 012, 010 SAY "Saldo disponivel (R$): " + AllTrim(Transform(nValOrig, cPicVlr)) OF oDlgVlr PIXEL
	If nTeto < nValOrig
		@ 025, 010 SAY "Limitado ao saldo de origem disponivel (R$): " + AllTrim(Transform(nTeto, cPicVlr)) OF oDlgVlr PIXEL
	ElseIf !lWhen
		@ 025, 010 SAY "O Valor para <b>Razão especial F</b> não pode ser editado." OF oDlgVlr PIXEL
	EndIf
	@ 040, 010 SAY "Valor (R$):" OF oDlgVlr PIXEL
	@ 038, 070 GET oGetVlr VAR nValor PICTURE cPicVlr OF oDlgVlr PIXEL SIZE 70, 10 WHEN lWhen 

	@ 060, 070 BUTTON "OK" OF oDlgVlr PIXEL SIZE 40, 15 ACTION VldOkValor(nValor, nValOrig, nTeto, cTipo, oGetVlr, oDlgVlr)
	@ 060, 120 BUTTON "Cancelar" OF oDlgVlr PIXEL SIZE 40, 15 ACTION (lOK := .F., oDlgVlr:End())

	ACTIVATE DIALOG oDlgVlr CENTERED

Return IIf(lOK, nValor, 0)

//-----------------------------------------------------------------------------
/*/{Protheus.doc} VldOkValor
Validacao do botao OK da janela de valor (DupClique): o valor nao pode
ser zero/negativo nem ultrapassar o teto (nTeto - saldo do titulo, ou o
saldo de origem ainda disponivel quando for o menor dos dois).
@type Function Static
@param nValor, numeric, valor informado pelo usuario na janela
@param nValOrig, numeric, saldo do titulo posicionado
@param nTeto, numeric, valor maximo aceito (<= nValOrig)
@param cTipo, character, "ORI" ou "DES" (so para o texto das mensagens)
@param oGetVlr, object, campo GET do valor, recebe o foco de volta se o
        valor informado for invalido
@param oDlgVlr, object, dialogo da janela de valor, encerrado quando a
        validacao passa
@author Odair Junior
@since 08/2026
/*/
//-----------------------------------------------------------------------------
Static Function VldOkValor(nValor as Numeric, nValOrig as Numeric, nTeto as Numeric, cTipo as Character, oGetVlr as Object, oDlgVlr as Object)

	If nValor <= 0 .Or. nValor > nTeto
		If nTeto < nValOrig
			FWAlertWarning("Informe um valor maior que zero e menor ou igual ao saldo de origem ainda disponivel (" + Transform(nTeto, cPicVlr) + ").", "ATENÇÃO")
		Else
			FWAlertWarning("Informe um valor maior que zero e menor ou igual ao saldo disponivel.", "ATENÇÃO")
		EndIf
		oGetVlr:SetFocus()
		Return
	EndIf

	If nValor < nValOrig
		FWAlertWarning("ATENCAO: o valor informado e menor que o saldo do titulo." + CRLF + ;
			"Sera realizada uma BAIXA PARCIAL - o titulo " + If(cTipo == "ORI", "de origem", "de destino") + ;
			" NAO sera liquidado, permanecendo em aberto o saldo remanescente.", "Aviso de Baixa Parcial")
	EndIf

	lOK := .T.
	oDlgVlr:End()

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} ProcOper
Valida o historico expandido e a divergencia entre os subtotais de Origem e
Destino, confirma com o usuario e processa a transferencia em uma unica
transacao: baixa dos creditos de origem e geracao do Adiantamento/Memo ou
baixa dos titulos de NF no destino.
@type Function Static
@author Odair Junior
@since 08/2026
@history 07/10/2026	,Plinio Ribeiro	,MIT031
/*/
//-----------------------------------------------------------------------------
Static Function ProcOper()

	Local aPergsCpl 	as Array
	Local aRetCpl   	as Array
	Local cErrCpl		as Character
	Local cChaveEstorno as Character
	Local cNomeOri      as Character
	Local cNomeDes      as Character
	Local lErro         as Logical

	If nQtOrigem == 0
		FWAlertWarning("Selecione ao menos um credito de origem para transferir.", "ATENÇÃO")
		Return
	EndIf

	If lOperBaixaNF

		If nQtDestino == 0
			FWAlertWarning("Selecione ao menos um titulo de NF do destino para compensacao.", "ATENÇÃO")
			Return
		EndIf

		// Chamado 001070: Origem maior que Destino e aceito - as NF do destino
		// sao compensadas e a diferenca vira titulo NCC (TRF) no cliente destino,
		// baixando da origem o total informado. Destino maior que Origem
		// continua bloqueado (a tela ja limita o destino ao saldo de origem).
		If nVlDifer < 0
			FWAlertWarning("Os valores de Origem (" + Trim(Transform(nVlOrigem,cPicVlr)) + ") " + ;
				"e Destino (" + Trim(Transform(nVlDestino,cPicVlr)) + ") " 						+ ;
				"estao divergentes em " + Trim(Transform(nVlDifer,cPicVlr)) + "." 		+ CRLF 	+ ;
				"Ajuste os valores informados nos titulos marcados ate a Origem e o " 			+ ;
				"Destino baterem exatamente antes de processar.", "Divergencia de Valores")
			Return
		EndIf

	EndIf

	If !lOperBaixaNF .Or. nVlDifer > 0

		If lOperBaixaNF
			// Natureza do credito (FS_C012301): a GeraAdto da NF troca a natureza
			// do array; aqui volta ao parametro para o titulo NCC da diferenca.
			__aParam[DEF_NATCRED] := PadR(SuperGetMV("FS_C012301",.F.,"10108"),GetSx3Cache("E1_NATUREZ","X3_TAMANHO"))
			FWAlertInfo("O valor de Origem (" + Trim(Transform(nVlOrigem,cPicVlr)) + ") e maior que o de " + ;
				"Destino (" + Trim(Transform(nVlDestino,cPicVlr)) + ")." + CRLF + ;
				"A diferenca de " + Trim(Transform(nVlDifer,cPicVlr)) + " sera gerada como titulo NCC " + ;
				"(prefixo TRF) no cliente destino. Informe a seguir os dados desse titulo.", "Diferenca de Valores")
		EndIf

		__aParam[DEF_XTPSAP]   := Posicione("SED", 1, xFilial("SED") + __aParam[DEF_NATCRED], "ED_XTIPO")
		__aParam[DEF_XNUMATR]  := Space(GetSx3Cache("E1_XNUMATR","X3_TAMANHO"))
		__aParam[DEF_XREFER]   := Space(GetSx3Cache("E1_XREFER" ,"X3_TAMANHO"))
		__aParam[DEF_XCODRAZ]  := Space(GetSx3Cache("E1_XCODRAZ","X3_TAMANHO"))
		__aParam[DEF_XFORMA]   := Space(GetSx3Cache("E1_XFORMA"	,"X3_TAMANHO"))

		If nQtOrigem = 1
			(cAliasOri)->(DbGoTop())
			While (cAliasOri)->(!Eof())
				If (cAliasOri)->E1_SALDO2 > 0
					SE1->(DbGoTo((cAliasOri)->RECSE1))
					If !Empty(SE1->E1_XTPSAP)
						__aParam[DEF_XTPSAP]:= SE1->E1_XTPSAP
					EndIf
					__aParam[DEF_XNUMATR]	:= SE1->E1_XNUMATR
					__aParam[DEF_XREFER]	:= SE1->E1_XREFER
					__aParam[DEF_XCODRAZ]	:= SE1->E1_XCODRAZ
					__aParam[DEF_XFORMA]	:= SE1->E1_XFORMA
					Exit
				EndIf
				(cAliasOri)->(DbSkip())
			End
		EndIf

		// Chamado 001070 (reteste 15/12): Empresa e Divisao do titulo NCC vem do
		// primeiro titulo de NF do destino marcado (diferenca na Baixa de NF) ou,
		// sem ele, do primeiro credito de origem marcado que tenha a informacao.
		// O usuario confere e completa na tela "Titulo NCC" (campos obrigatorios).
		__aParam[DEF_XEMP]   := Space(GetSx3Cache("E1_XEMP"  ,"X3_TAMANHO"))
		__aParam[DEF_XDIVIS] := Space(GetSx3Cache("E1_XDIVIS","X3_TAMANHO"))
		__aParam[DEF_XFIL]   := Space(GetSx3Cache("E1_XFIL"  ,"X3_TAMANHO"))
		If lOperBaixaNF
			(cAliasDes)->(DbGoTop())
			While (cAliasDes)->(!Eof())
				If (cAliasDes)->E1_SALDO2 > 0
					SE1->(DbGoTo((cAliasDes)->RECSE1))
					If SE1->(!Eof()) .And. !Empty(SE1->E1_XEMP + SE1->E1_XDIVIS)
						__aParam[DEF_XEMP]   := SE1->E1_XEMP
						__aParam[DEF_XDIVIS] := SE1->E1_XDIVIS
						__aParam[DEF_XFIL]   := SE1->E1_XFIL
						Exit
					EndIf
				EndIf
				(cAliasDes)->(DbSkip())
			End
		EndIf
		If Empty(__aParam[DEF_XEMP] + __aParam[DEF_XDIVIS])
			(cAliasOri)->(DbGoTop())
			While (cAliasOri)->(!Eof())
				If (cAliasOri)->E1_SALDO2 > 0
					SE1->(DbGoTo((cAliasOri)->RECSE1))
					If SE1->(!Eof()) .And. !Empty(SE1->E1_XEMP + SE1->E1_XDIVIS)
						__aParam[DEF_XEMP]   := SE1->E1_XEMP
						__aParam[DEF_XDIVIS] := SE1->E1_XDIVIS
						__aParam[DEF_XFIL]   := SE1->E1_XFIL
						Exit
					EndIf
				EndIf
				(cAliasOri)->(DbSkip())
			End
		EndIf

		While .T.
			aPergsCpl := {}
			aAdd(aPergsCpl, {1, "Tipo Doc. CAOA"	, __aParam[DEF_XTPSAP] 	, "", ".T.", "ZE8", ".T.", 30, .T.})	//01
			aAdd(aPergsCpl, {1, "Num. atribuição"	, __aParam[DEF_XNUMATR] , "", ".T.", ""	  , ".T.", 70, .F.})	//02
			aAdd(aPergsCpl, {1, "Referência"		, __aParam[DEF_XREFER] 	, "", ".T.", ""   , ".T.", 70, .F.})	//03
			aAdd(aPergsCpl, {1, "Razão Especial"	, __aParam[DEF_XCODRAZ] , "", ".T.", "ZZU", ".T.", 20, .F.})	//04
			aAdd(aPergsCpl, {1, "Forma Recebimento"	, __aParam[DEF_XFORMA] 	, "", ".T.", "VW" , ".T.", 30, .F.})	//05
			aAdd(aPergsCpl, {1, "Empresa"			, __aParam[DEF_XEMP]	, "", ".T.", AllTrim(GetSx3Cache("E1_XEMP","X3_F3"))  , ".T.", 30, .T.})	//06 - Chamado 001070
			aAdd(aPergsCpl, {1, "Divisão"			, __aParam[DEF_XDIVIS]	, "", ".T.", AllTrim(GetSx3Cache("E1_XDIVIS","X3_F3")), ".T.", 30, .T.})	//07 - Chamado 001070
			If !ParamBox(aPergsCpl, "Titulo NCC", @aRetCpl, , , .T., 0, 0, , , .F., .F.)
				Return
			EndIf
			__aParam[DEF_XTPSAP]   := aRetCpl[01]
			__aParam[DEF_XNUMATR]  := aRetCpl[02]
			__aParam[DEF_XREFER]   := aRetCpl[03]
			__aParam[DEF_XCODRAZ]  := aRetCpl[04]
			__aParam[DEF_XFORMA]   := aRetCpl[05]
			__aParam[DEF_XEMP]     := aRetCpl[06]
			__aParam[DEF_XDIVIS]   := aRetCpl[07]
			cErrCpl	:= ""
			If !ExistCPO("ZE8",__aParam[DEF_XTPSAP])
				cErrCpl := "Tipo Doc. CAOA '" + AllTrim(__aParam[DEF_XTPSAP]) + "' nao encontrado no cadastro (ZE8)."
			ElseIf !Empty(__aParam[DEF_XCODRAZ]) .And. !ExistCPO("ZZU",__aParam[DEF_XCODRAZ])
				cErrCpl := "Razão Especial '" + AllTrim(__aParam[DEF_XCODRAZ]) + "' nao encontrada no cadastro (ZZU)."
			ElseIf !Empty(__aParam[DEF_XFORMA]) .And. Empty(FWGetSX5("VW",__aParam[DEF_XFORMA]))
				cErrCpl := "Forma de Recebimento '" + AllTrim(__aParam[DEF_XFORMA]) + "' nao encontrada na Tabela 'VW' (SX5)."
			ElseIf Empty(__aParam[DEF_XEMP]) .Or. Empty(__aParam[DEF_XDIVIS])
				cErrCpl := "Informe a Empresa e a Divisão do titulo NCC."
			EndIf
			If Empty(cErrCpl)
				Exit
			EndIf
			FWAlertWarning(cErrCpl + CRLF + "Use a lupa (F3) para escolher uma informação válida.", "ATENÇÃO")
		End

	EndIf

	// Exibe Origem e Destino na confirmacao - o Cliente Destino pode ser
	// diferente do Cliente Origem, e no Adiantamento o destinatario nao
	// aparece em nenhum grid da tela.
	
	cNomeOri := "Cliente Origem: "  + __aParam[DEF_CLIORI] + " / Loja " + __aParam[DEF_LOJORI] + " - " 
	cNomeOri += AllTrim(Posicione("SA1", 1, xFilial("SA1") + __aParam[DEF_CLIORI] + __aParam[DEF_LOJORI], "A1_NOME"))
	cNomeDes := "Cliente Destino: " + __aParam[DEF_CLIDES] + " / Loja " + __aParam[DEF_LOJDES] + " - " 
	cNomeDes += AllTrim(Posicione("SA1", 1, xFilial("SA1") + __aParam[DEF_CLIDES] + __aParam[DEF_LOJDES], "A1_NOME"))

	If !FWAlertYesNo("Confirma a operação nas condicoes apresentadas?" + CRLF + CRLF + cNomeOri + CRLF + cNomeDes ,"F0123001")
		Return
	EndIf

	cChaveEstorno := FWUUIDV4(.T.)
	cTextoErro    := ""
	cTextoMens	  := ""

	FWMsgRun(, {|oSay| lErro := ExecTrans(cChaveEstorno, oSay)}, "Processando a operação", "Aguarde...")

	cTextoErro += "Dos [" + cValToChar(nQtOrigem) + "] creditos de origem selecionados, processamento " + IIf(lErro, "NAO concluido (rollback efetuado).", "concluido com sucesso.") + CRLF
	cTextoErro += "Chave de agrupamento da transferencia: " + cChaveEstorno + CRLF

	MemoWrite(cPastaErro + cNomeErro, cTextoErro)

	If lErro
		FWAlertError(cTextoErro, "F0123001 - Erro no processamento")
	Else
		// Fecha a tela de transferencia ANTES do alerta de sucesso (nao depois) -
		// encerrar oDlgTrf enquanto o FWAlertSuccess ainda esta na tela deixava a
		// tela de transferencia em branco em vez de simplesmente fechar.
		If oDlgTrf <> Nil
			oDlgTrf:End()
		EndIf
		FWAlertSuccess(	"Transferencia realizada com sucesso." + CRLF + CRLF + cTextoMens + CRLF + "Chave de agrupamento: " + cChaveEstorno, "MENSAGEM")
	EndIf

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} ExecTrans
Executa a baixa do(s) credito(s) de origem e, em seguida, a geracao do
Adiantamento/Memo ou a baixa do(s) titulo(s) de NF de destino, em uma unica
transacao (rollback automatico se qualquer etapa falhar). Chamada de dentro
do FWMsgRun (tela de espera), atualizando o texto exibido a cada etapa.
@type Function Static
@param cChaveEstorno, character, chave de agrupamento da transferencia
@param oSay, object, objeto de mensagem do FWMsgRun (pode vir Nil)
@author Odair Junior
@since 09/2026
@return logical, lErro, .T. se algo falhou (rollback ja efetuado)
/*/
//-----------------------------------------------------------------------------
Static Function ExecTrans(cChaveEstorno as character, oSay as object) as Logical

	Local cIdNCC	as Character
	Local lErro 	as Logical

	lErro := .F.

	BEGIN TRANSACTION

		If __aParam[DEF_OPERDES] == FS_OP_GERANCC

			If oSay <> Nil
				oSay:SetText("Gerando titulo NCC no destino...")
			EndIf
			lErro := !GeraAdto(cChaveEstorno,@cIdNCC)

			If !lErro
				If oSay <> Nil
					oSay:SetText("Baixando credito(s) de origem...")
				EndIf
				lErro := !BaixaOrig(cChaveEstorno,cIdNCC)
			EndIf

		Else

			// Chamado 001070: Origem maior que Destino - gera primeiro o NCC da
			// diferenca no destino (antes da GeraAdto das NF, que troca natureza e
			// campos do array __aParam).
			cIdNCC := ""
			If nVlDifer > 0
				If oSay <> Nil
					oSay:SetText("Gerando titulo NCC da diferenca no destino...")
				EndIf
				lErro := !GeraAdto(cChaveEstorno, @cIdNCC, nVlDifer)
			EndIf

			(cAliasDes)->(DbGoTop())
			While (cAliasDes)->(!Eof()) .And. !lErro
				If AllTrim((cAliasDes)->E1_XCODRAZ) == "F" .And. (cAliasDes)->E1_SALDO2 > 0 
					SE1->(DbGoTo((cAliasDes)->RECSE1))				
					If (lErro := SE1->(Eof()) .Or. SE1->E1_SALDO <= 0)
						cTextoErro += "Titulo de destino nao encontrado ou sem saldo: " + (cAliasDes)->E1_NUM + CRLF
						Exit
					Else
						If oSay <> Nil
							oSay:SetText("Gerando titulo NCC no destino...")
						EndIf
						lErro := !GeraAdto(cChaveEstorno) //,@cIdNCC)
					EndIf
				EndIf
				(cAliasDes)->(DbSkip())
			End

			If !lErro
				If oSay <> Nil
					oSay:SetText("Baixando credito(s) de origem...")
				EndIf
				lErro := !BaixaOrig(cChaveEstorno, cIdNCC)
			EndIf

			If !lErro
				If oSay <> Nil
					oSay:SetText("Baixando (compensando) titulo(s) de destino...")
				EndIf
				lErro := !BaixaDest(cChaveEstorno)
			EndIf

		EndIf

		If lErro
			DisarmTransaction()
		EndIf

	END TRANSACTION

Return lErro

//-----------------------------------------------------------------------------
/*/{Protheus.doc} ExecEstor
Executa o estorno dos titulos selecionados pelo usuario (cancela/reverte o
destino e recompoe o saldo na origem, apenas para os itens marcados no
browse de selecao) em uma unica transacao (rollback automatico se qualquer
etapa falhar). Chamada de dentro do FWMsgRun (tela de espera), atualizando
o texto exibido a cada etapa.
@type Function Static
@param cChaveEstorno, character, chave de agrupamento da transferencia
@param oSay, object, objeto de mensagem do FWMsgRun (pode vir Nil)
@param aFiltroDest, array ou Nil, titulos de destino marcados para estornar
@param aFiltroOrig, array ou Nil, creditos de origem marcados para estornar
@author Odair Junior
@since 09/2026
@return logical, lErro, .T. se algo falhou (rollback ja efetuado)
/*/
//-----------------------------------------------------------------------------
Static Function ExecEstor(oSay as object, aSelEst as array) as Logical
	
	Local aBaixa	as Array
	Local aChave	as Array
	Local aRecSE1	as Array

	Local cAlias	as Character
	Local cQuery	as Character
	Local cHistor	as Character
	Local cError	as Character

	Local nRecSE1	As Numeric
	Local nI 		as Numeric
	Local nX		as Numeric

    //Variável alimentada na Funcao Sel070Baixa()
    Private aBaixaSE5   	:= {}

	//Variáveis de controle do ExecAuto
	Private lMSHelpAuto    	:= .T.
	Private lAutoErrNoFile 	:= .T.
	Private lMsErroAuto    	:= .F.

	BEGIN TRANSACTION

		aChave	:= {}
		aRecSE1	:= {}

		For nI := 1 To Len(aSelEst)

			If aScan(aChave,aSelEst[nI][12]) = 0
				aAdd(aChave,aSelEst[nI][12])
			EndIf

            SE5->(DbGoTo(aSelEst[nI][13]))

			oSay:cCaption := "Estornando Baixa Titulo: " + SE5->(E5_PREFIXO+'-'+E5_NUMERO+'/'+E5_PARCELA+' '+E5_TIPO)
			ProcessMessages()

			SE1->(DbSetOrder(1)) //E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO
			If SE1->(!DbSeek(SE5->(E5_FILIAL+E5_PREFIXO+E5_NUMERO+E5_PARCELA+E5_TIPO)))
				cTextoErro 	+= "Falha no Cancelamento da Baixa. PREF:"+SE5->(E5_PREFIXO+" NUM:"+E5_NUMERO+" PARC:"+E5_PARCELA) + " título não encontrado." + CRLF
				lMsErroAuto := .T. 
				Exit
			EndIf

			nRecSE1	:= SE1->(RecNo())

			// SEL070BAIXA - Seleciona as baixas a cancelar
			// Parametros: (cTipoDoc,cPrefixo,cNum,cParcela,cTipo,[nTotAdto],[lBaixaAbat],cCliente,cLoja,[nVlrBaixa],[lTransf],[lBxCec],[lBxLiq],[lSigaloja],[lTipBxCP],[cSeq],[nTotComp]) 
			// Retorno : aBaixas(array_of_record). Contem os registros de baixas ja realizadas para serem canceladas.
			// Cada registro corresponde a uma baixa com informações do título em String: Prefixo, Numero, Parcela, Tipo, Cliente, Loja, Data, Valor e Sequencia de baixa.

			Sel070Baixa("VL /V2 /BA /RA /CP /LJ /"+MV_CRNEG	,SE5->E5_PREFIXO	,SE5->E5_NUMERO ,SE5->E5_PARCELA            ;
															,SE5->E5_TIPO		,/*nTotAdto*/	,/*lBaixaAbat*/             ;
															,SE5->E5_CLIFOR		,SE5->E5_LOJA   ,/*nVlrBaixa*/	            ;
															,/*lTransf*/	    ,/*lBxCec*/     ,/*lBxLiq*/                 ;
															,/*lSigaloja*/	    ,/*lTipBxCP*/   ,/*cSeq*/   ,/*nTotComp*/   )

			If Empty(aBaixaSE5)
				cTextoErro 	+= "Falha no Cancelamento da Baixa. PREF:"+SE5->(E5_PREFIXO+" NUM:"+E5_NUMERO+" PARC:"+E5_PARCELA) + " baixa não encontrada." + CRLF
				lMsErroAuto := .T. 
				Exit
			EndIf

			SE5->(DbGoTo(aSelEst[nI][13]))

			aSort(aBaixaSE5,,,{|x,y|x[9]<y[9]}) //Ordena pela Sequencia da Baixa

			If (nX := aScan(aBaixaSE5, {|x|x[7]==SE5->E5_DATA .And. x[8]==SE5->E5_VALOR .And. AllTrim(x[9])==AllTrim(SE5->E5_SEQ)})) = 0
				cTextoErro 	+= "Falha no Cancelamento da Baixa. PREF:"+SE5->(E5_PREFIXO+" NUM:"+E5_NUMERO+" PARC:"+E5_PARCELA) + " sequencia não encontrada." + CRLF
				lMsErroAuto := .T. 
				Exit
			EndIf

			cHistor	:= AllTrim(SE5->E5_HISTOR)
			If Upper(Left(cHistor,21)) == "TRANSFERENCIA CLIENTE"
				cHistor := "CANCEL.TRANSF.CLIENTE" + Trim(SubStr(cHistor,22))
			EndIf

			aBaixa  :=  {   {"E1_FILIAL"    ,SE5->E5_FILIAL     ,Nil    },;
							{"E1_PREFIXO"   ,SE5->E5_PREFIXO    ,Nil    },;
							{"E1_NUM"       ,SE5->E5_NUMERO     ,Nil    },;
							{"E1_PARCELA"   ,SE5->E5_PARCELA    ,Nil    },;
							{"E1_TIPO"      ,SE5->E5_TIPO       ,Nil    },;
							{"AUTMOTBX"     ,SE5->E5_MOTBX		,Nil    },;
							{"AUTDTBAIXA"   ,dDataBase          ,Nil    },;
							{"AUTDTCREDITO" ,dDataBase          ,Nil    },;
							{"AUTHIST"      ,cHistor            ,Nil    },;
							{"AUTJUROS"     ,0                  ,Nil,.T.},;
							{"AUTVALREC"    ,SE5->E5_VALOR      ,Nil    }   }

			lMSHelpAuto    	:= .T.
			lAutoErrNoFile 	:= .T.
			lMsErroAuto		:= .F.
			
			MSExecAuto({|x,y,z,w|Fina070(x,y,z,w)},aBaixa,5,.F.,nX)

			If lMsErroAuto
				cError := "Falha no Cancelamento da Baixa do Titulo - PREF:"+SE5->(E5_PREFIXO+" NUM:"+E5_NUMERO+" PARC:"+E5_PARCELA) + CRLF
				aBaixa := GetAutoGRLog()
				For nX := 1 To Len(aBaixa)
					cError += aBaixa[nX] + CRLF
				Next			
				fErase(NomeAutoLog())
				cTextoErro += cError
				Exit
			Else
				SE5->(DbGoTo(aSelEst[nI][13]))
				RecLock("SE5",.F.)
				SE5->E5_XCHTRF  := ""
				SE5->(MsUnLock())
				If aScan(aRecSE1,nRecSE1) = 0
					aAdd(aRecSE1,nRecSE1)
					SE1->(DbGoTo(nRecSE1))
					RecLock("SE1",.F.)
					SE1->E1_HIST	:= PadR(StrTran(cHistExt,CRLF," "),GetSX3Cache("E1_HIST","X3_TAMANHO"))
					SE1->E1_XOBSJUT := IIf(Empty(SE1->E1_XOBSJUT),"",AllTrim(SE1->E1_XOBSJUT)+CRLF+CRLF) + "CANCEL.TRANSF.CLIENTE:" + CRLF + AllTrim(cHistExt)
					SE1->(MsUnLock())
				EndIf
			EndIf

			aBaixaSE5 := {}

		Next

		If !lMsErroAuto .And. !Empty(aChave)
		
			For nI := 1 To Len(aChave)

				aBaixa	:= {" ",xFilial("SE1"),PadR(aChave[nI],GetSX3Cache("E1_XCHTRF","X3_TAMANHO"))}

				cQuery	:= "SELECT R_E_C_N_O_ AS REGSE1 FROM " + RetSqlName("SE1") + " "
				cQuery 	+= "WHERE D_E_L_E_T_ = ? AND E1_FILIAL = ? AND E1_XCHTRF = ?"

				cAlias	:= MPSysOpenQuery(cQuery,,,,aBaixa)
				
				While (cAlias)->(!Eof())

					SE1->(DbGoTo((cAlias)->REGSE1))

					If SE1->(Eof()) .Or. SE1->(Deleted())
						cTextoErro 	:= "Falha no Estorno da Transferencia - Titulo não localizado."
						lMsErroAuto	:= .T.
						Exit
					EndIf

					oSay:cCaption := "Estornando Transferencia Titulo: " + SE1->(E1_PREFIXO+'-'+E1_NUM+'/'+E1_PARCELA+' '+E1_TIPO)
					ProcessMessages()

					RecLock("SE1",.F.)
					SE1->E1_HIST	:= PadR(StrTran(cHistExt,CRLF," "),GetSX3Cache("E1_HIST","X3_TAMANHO"))
					SE1->E1_XOBSJUT := IIf(Empty(SE1->E1_XOBSJUT),"",AllTrim(SE1->E1_XOBSJUT)+CRLF+CRLF) + "CANCEL.TRANSF.CLIENTE:" + CRLF + AllTrim(cHistExt)
					SE1->(MsUnLock())

					aBaixa  :=  {   {"E1_FILIAL"    ,SE1->E1_FILIAL     ,Nil    },;
									{"E1_PREFIXO"   ,SE1->E1_PREFIXO    ,Nil    },;
									{"E1_NUM"       ,SE1->E1_NUM        ,Nil    },;
									{"E1_PARCELA"   ,SE1->E1_PARCELA    ,Nil    },;
									{"E1_TIPO"      ,SE1->E1_TIPO       ,Nil    },;
									{"E1_CLIENTE"   ,SE1->E1_CLIENTE	,Nil    },;
									{"E1_LOJA"      ,SE1->E1_LOJA       ,Nil    }   }

					aBaixa  :=  FWVetByDic(aBaixa,"SE1")

					lMSHelpAuto    	:= .T.
					lAutoErrNoFile 	:= .T.
					lMsErroAuto		:= .F.
					
					MSExecAuto({|x,y|Fina040(x,y)},aBaixa,5)

					If lMsErroAuto
						cError := "Falha no Estorno do Titulo da Transferencia - PREF:"+SE1->(E1_PREFIXO+" NUM:"+E1_NUM+" PARC:"+E1_PARCELA) + CRLF
						aBaixa := GetAutoGRLog()
						For nX := 1 To Len(aBaixa)
							cError += aBaixa[nX] + CRLF
						Next			
						fErase(NomeAutoLog())
						cTextoErro += cError
						Exit
					EndIf

					(cAlias)->(DbSkip())

				End

				(cAlias)->(DbCloseArea())

				If lMsErroAuto
					Exit
				EndIf

			Next

		EndIf

		If lMsErroAuto
			DisarmTransaction()
		EndIf

	END TRANSACTION

Return lMsErroAuto

//-----------------------------------------------------------------------------
/*/{Protheus.doc} GeraAdto
Gera um titulo de Adiantamento/Memo no Cliente/Loja de destino, com o valor
total transferido da origem, gravando a chave de agrupamento e a referencia
ao cliente de origem.
@type Function Static
@param cChaveEstorno, character, chave de agrupamento da transferencia
@author Odair Junior
@since 08/2026
@history 07/10/2026	,Plinio Ribeiro	,Ajustes MIT031
@history 17/11/2026	,Plinio Ribeiro	,Chamado 000975
@return logical, TRUE=Titulo foi gerado com sucesso; FALSE=Falha na geracao do Titulo
/*/
//-----------------------------------------------------------------------------
Static Function GeraAdto(cChaveEstorno as Character, cIdNCC as Character, nValDif as Numeric) as Logical

	Local aTitulo      	as Array
	Local aLogErro    	as Array
	Local cXEmp			as Character
	Local cXDivis		as Character
	Local cXFil			as Character
	Local cQuery		as Character
	Local cNumero		as Character
	Local cParcela		as Character
	Local cPrefixo		as Character
	Local cHistor		as Character
	Local dDtEmis		as Date
	Local dDtVenc		as Date
	Local dDtVRea		as Date
	Local nValTit		as Numeric
	Local nAux        	as Numeric

	Default cIdNCC		:= ""
	Default nValDif		:= 0

	// Chamado 001070: nValDif > 0 = NCC da diferenca (Origem maior que Destino)
	// na Baixa de NF; segue o mesmo caminho do Gerar titulo NCC (prefixo TRF).
	If __aParam[DEF_OPERDES] == FS_OP_GERANCC .Or. nValDif > 0

		//Prefixo do titulo
		cPrefixo:= "TRF"
		
		//Geracao do proximo numero do titulo
		nAux	:= GetSX3Cache("E1_NUM","X3_TAMANHO")
		cQuery 	:= "SELECT NVL(MAX(E1_NUM),'" + StrZero(0,nAux) + "') NUMERO FROM " + RetSqlName("SE1") + " "
		cQuery 	+= "WHERE E1_FILIAL = ? AND E1_PREFIXO = ? AND E1_TIPO = ? AND E1_NUM BETWEEN ? AND ?"
		aTitulo	:= {xFilial("SE1"),cPrefixo,FS_TIPO_NCC,Replicate("0",nAux),Replicate("9",nAux)}
		cHistor	:= MpSysExecScalar(ChangeQuery(cQuery),"NUMERO",aTitulo)

		//Incrementa o numero e valida se pode ser utilizado - Chamado 000975
		cQuery  := "SELECT E1_NUM NUMERO FROM " + RetsqlName("SE1") + " "
		cQuery 	+= "WHERE E1_FILIAL = ? AND E1_PREFIXO = ? AND E1_TIPO = ? AND E1_NUM = ? "
		While !Empty(cHistor)
			cNumero := Soma1(cHistor)
			aTitulo	:= {xFilial("SE1"),cPrefixo,FS_TIPO_NCC,cNumero}
			cHistor	:= MpSysExecScalar(ChangeQuery(cQuery),"NUMERO",aTitulo)
		End

		//Parcela do titulo
		cParcela := AllTrim(SuperGetMV("MV_1DUP", .F., "1"))
		If !("A" $ cParcela)
			cParcela := StrZero(1, GetSx3Cache("E1_PARCELA","X3_TAMANHO"))
		EndIf

		dDtEmis	:= dDataBase
		dDtVenc	:= dDataBase
		dDtVRea	:= DataValida(dDataBase)

		nValTit	:= If(nValDif > 0, nValDif, nVlOrigem)

		// Chamado 001070: Empresa/Divisao/Filial (E1_XEMP/E1_XDIVIS/E1_XFIL) do
		// NCC: os conferidos na tela "Titulo NCC" (ProcOper), que ja vem da NF
		// do destino ou do credito de origem (reteste 15/12).
		cXEmp	:= If(ValType(__aParam[DEF_XEMP]) == "C"  , __aParam[DEF_XEMP]  , "")
		cXDivis	:= If(ValType(__aParam[DEF_XDIVIS]) == "C", __aParam[DEF_XDIVIS], "")
		cXFil	:= If(ValType(__aParam[DEF_XFIL]) == "C"  , __aParam[DEF_XFIL]  , "")

	Else

		cXEmp	:= SE1->E1_XEMP
		cXDivis	:= SE1->E1_XDIVIS
		cXFil	:= SE1->E1_XFIL


		cNumero	:= SE1->E1_NUM
		cParcela:= SE1->E1_PARCELA
		cPrefixo:= SE1->E1_PREFIXO

		dDtEmis	:= SE1->E1_EMISSAO
		dDtVenc	:= SE1->E1_VENCTO
		dDtVRea	:= SE1->E1_VENCREA

		nValTit	:= SE1->E1_SALDO

		__aParam[DEF_NATCRED]	:= SE1->E1_NATUREZ
		__aParam[DEF_XNUMATR]	:= SE1->E1_XNUMATR
		__aParam[DEF_XREFER]	:= SE1->E1_XREFER
		__aParam[DEF_XFORMA]	:= SE1->E1_XFORMA
		__aParam[DEF_XTPSAP]	:= SE1->E1_XTPSAP
		__aParam[DEF_XCODRAZ]	:= "A"

	EndIf

	cIdNCC	:= "CLIENTE: " 	+ __aParam[DEF_CLIDES] + '/' + __aParam[DEF_LOJDES] 
	cIdNCC	+= " TITULO: " 	+ cPrefixo + '-' + cNumero + '/' + cParcela 
	cIdNCC	+= " TIPO: " 	+ FS_TIPO_NCC

	cHistor	:= PadR(StrTran(AllTrim(cHistExt),CRLF," "),GetSX3Cache("E1_HIST","X3_TAMANHO"))

	aTitulo	:= 	{   {"E1_FILIAL"	,FWxFilial("SE1")		,Nil}, 	;
					{"E1_PREFIXO"	,cPrefixo				,Nil}, 	;
					{"E1_NUM"		,cNumero				,Nil}, 	;
					{"E1_PARCELA"	,cParcela				,Nil}, 	;
					{"E1_TIPO"		,FS_TIPO_NCC			,Nil}, 	;
					{"E1_EMISSAO"	,dDtEmis				,Nil}, 	;
					{"E1_VENCTO"	,dDtVenc				,Nil}, 	;
					{"E1_VENCREA"   ,dDtVRea				,Nil},	;
					{"E1_VALOR"		,nValTit				,Nil}, 	;
					{"E1_HIST"		,cHistor				,Nil}, 	;
					{"E1_CLIENTE"	,__aParam[DEF_CLIDES]	,Nil}, 	;
					{"E1_LOJA"		,__aParam[DEF_LOJDES]	,Nil}, 	;
					{"E1_NATUREZ"	,__aParam[DEF_NATCRED]	,Nil}, 	;
					{"E1_XNUMATR"	,__aParam[DEF_XNUMATR]	,Nil}, 	;
					{"E1_XREFER"	,__aParam[DEF_XREFER]	,Nil}, 	;
					{"E1_XCODRAZ"	,__aParam[DEF_XCODRAZ]	,Nil}, 	;
					{"E1_XFORMA"	,__aParam[DEF_XFORMA]	,Nil}, 	;
					{"E1_XTPSAP"	,__aParam[DEF_XTPSAP]	,Nil},	;
					{"E1_XOBSJUT"	,AllTrim(cHistExt)		,Nil},	;
					{"E1_XCHTRF"	,cChaveEstorno			,Nil}	}
					
	// Chamado 001070: antes so a Baixa de NF levava esses campos; o Gerar
	// titulo NCC (e o NCC da diferenca) ficava sem Empresa e Divisao.
	If !Empty(cXEmp)
		aAdd(aTitulo,{"E1_XEMP"		,cXEmp					,Nil})
	EndIf
	If !Empty(cXDivis)
		aAdd(aTitulo,{"E1_XDIVIS"	,cXDivis				,Nil})
	EndIf
	If !Empty(cXFil)
		aAdd(aTitulo,{"E1_XFIL"		,cXFil					,Nil})
	EndIf

	//aTitulo	:= FWVetByDic(aTitulo,"SE1",.F.) --> PCCRFO - 19/11/2026 - Chamado 000975 (desconsidera gatilhos)

	lMsErroAuto := .F.
	MSExecAuto({|x,y| Fina040(x,y)}, aTitulo, 3)

	If lMsErroAuto
		cTextoErro += "Erro na geracao do titulo:" + CRLF
		aLogErro := GetAutoGRLog()
		For nAux := 1 To Len(aLogErro)
			cTextoErro += aLogErro[nAux] + CRLF
		Next
	Else
		cTextoMens += "Cliente destino: " + AllTrim(__aParam[DEF_CLIDES]) + "/" + AllTrim(__aParam[DEF_LOJDES]) + " "
		cTextoMens += AllTrim(Posicione("SA1",1,xFilial("SA1")+__aParam[DEF_CLIDES]+__aParam[DEF_LOJDES],"A1_NOME")) + CRLF
		cTextoMens += "Titulo 'TRF " + AllTrim(cNumero) + " " + AllTrim(cParcela) + " " + FS_TIPO_NCC + "' "
		cTextoMens += "no valor de " + AllTrim(Transform(nValTit, cPicVlr)) + " gerado com sucesso." + CRLF
	EndIf

Return !lMsErroAuto

//-----------------------------------------------------------------------------
/*/{Protheus.doc} BaixaOrig
Executa a baixa (Fina070) de cada credito de origem marcado, pelo valor
definido pelo usuario. Replica o historico expandido na SE5 gerada.
@type Function Static
@param cChaveEstorno, character, chave de agrupamento da transferencia
@author Odair Junior
@since 08/2026
@history 08/10/2026	,Plinio Ribeiro	,MIT031
@return logical, lOk, .T. se todos os creditos de origem marcados foram
baixados com sucesso
/*/
//-----------------------------------------------------------------------------
Static Function BaixaOrig(cChaveEstorno as Character, cIdNCC as Character) as Logical

	Local aBaixa		as Array
	Local aLogErro		as Array
	Local aSaldo		as Array
	Local aRecSE1		as array
	Local cAutHist		as Character
	Local cIdSE1		as Character
	Local cMotBx		as Character
	Local lOk			as Logical
	Local nAux			as Numeric
	Local nProcessados	as Numeric
	Local nSaldoAnt		as Numeric
	Local nSaldo		as Numeric
	Local nValorBx		as Numeric
	Local nI			as Numeric

	Default	cIdNCC		:= ""

	lOk			:= .T.
	cMotBx		:= SuperGetMV("FS_C012302", .F., "TRF")
	nProcessados:= 0

	If __aParam[DEF_OPERDES] == FS_OP_BAIXANF
		aSaldo	:= {}
		(cAliasDes)->(DbGoTop())
		While (cAliasDes)->(!Eof())
			If (cAliasDes)->E1_SALDO2 > 0
				cIdSE1	:= "CLIENTE: "+(cAliasDes)->(E1_CLIENTE+'/'+E1_LOJA)
				cIdSE1	+= " TITULO: "+(cAliasDes)->(E1_PREFIXO+'-'+E1_NUM+'/'+E1_PARCELA)
				cIdSE1	+= " TIPO: "+(cAliasDes)->E1_TIPO
				aAdd(aSaldo,{(cAliasDes)->E1_SALDO2,cIdSE1})
			EndIf
			(cAliasDes)->(DbSkip())
		End
		// Chamado 001070: a diferenca (Origem maior que Destino) foi gerada como
		// NCC no destino pela GeraAdto; a origem tambem e baixada por ela.
		If nVlDifer > 0 .And. !Empty(cIdNCC)
			aAdd(aSaldo,{nVlDifer,cIdNCC})
		EndIf
	EndIf

	If __aParam[DEF_OPERDES] == FS_OP_GERANCC .Or. !Empty(aSaldo)
		
		aRecSE1	:= {}

		(cAliasOri)->(DbGoTop())
		While (cAliasOri)->(!Eof()) .And. lOk

			If (cAliasOri)->E1_SALDO2 > 0

				nProcessados++

				DbSelectArea("SE1")
				SE1->(DbSetOrder(1))
				SE1->(DbGoTo((cAliasOri)->RECSE1))

				If SE1->(Eof()) .Or. SE1->E1_SALDO <= 0
					cTextoErro += "Credito de origem nao encontrado ou sem saldo: " + (cAliasOri)->E1_NUM + CRLF
					lOk := .F.
					Exit
				EndIf

				cIdSE1    	:= SE1->(E1_CLIENTE + "/" + E1_LOJA + " " + E1_PREFIXO + E1_NUM + E1_PARCELA + E1_TIPO)
				nSaldoAnt	:= SE1->E1_SALDO
				nSaldo		:= (cAliasOri)->E1_SALDO2

				If __aParam[DEF_OPERDES] == FS_OP_GERANCC
					aSaldo 	:= {{nSaldo,cIdNCC}}
					If Empty(aSaldo[01][02])
						aSaldo[01][02]	:= "CLIENTE: "+SE1->(E1_CLIENTE+'/'+E1_LOJA)
						aSaldo[01][02]	+= " TITULO: "+SE1->(E1_PREFIXO+'-'+E1_NUM+'/'+E1_PARCELA)
						aSaldo[01][02]	+= " TIPO: "+SE1->E1_TIPO
					EndIf
				EndIf

				nI := 0
				While nSaldo > 0

					If !(lOk := ++nI <= Len(aSaldo))
						cTextoErro += "Erro no saldo do credito de origem " + SE1->E1_NUM + "/" + SE1->E1_PARCELA + CRLF
						Exit
					EndIf

					If aSaldo[nI][01] > 0

						cAutHist		:= "TRANSFERENCIA " + AllTrim(aSaldo[nI][02])
						nValorBx		:= Min(nSaldo,aSaldo[nI][01])
						nSaldo			:= Round(nSaldo - nValorBx, 2)
						aSaldo[nI][01]	:= Round(aSaldo[nI][01] - nValorBx, 2)

						aBaixa 	:=	{	{"E1_FILIAL"	,SE1->E1_FILIAL		,Nil	},	;
										{"E1_PREFIXO"	,SE1->E1_PREFIXO	,Nil	},	;
										{"E1_NUM"		,SE1->E1_NUM		,Nil	},	;
										{"E1_PARCELA"	,SE1->E1_PARCELA	,Nil	},	;
										{"E1_TIPO"		,SE1->E1_TIPO		,Nil	},	;
										{"AUTMOTBX"		,cMotBx				,Nil	},	;
										{"AUTDTBAIXA"	,dDataBase			,Nil	},	;
										{"AUTDTCREDITO"	,dDataBase			,Nil	},	;
										{"AUTHIST"		,cAutHist			,Nil	},	;
										{"AUTJUROS"		,0					,Nil,.T.},	;
										{"AUTVALREC"	,nValorBx			,Nil	}	}

						lMsErroAuto := .F.
						MSExecAuto({|x,y| Fina070(x,y)}, aBaixa, 3)

						If lMsErroAuto
							cTextoErro += "Erro na baixa do credito de origem " + SE1->E1_NUM + "/" + SE1->E1_PARCELA + ":" + CRLF
							aLogErro := GetAutoGRLog()
							For nAux := 1 To Len(aLogErro)
								cTextoErro += aLogErro[nAux] + CRLF
							Next
							lOk := .F.
							Exit
						Else
							SE1->(DbGoTo((cAliasOri)->RECSE1))
							If  SE5->(E5_FILIAL+E5_PREFIXO+E5_NUMERO+E5_PARCELA+E5_TIPO+E5_CLIFOR+E5_LOJA) == SE1->(E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO+E1_CLIENTE+E1_LOJA) .And. ;
								SE5->E5_VALOR = nValorBx .And. SE5->E5_RECPAG == "P" .And. Empty(SE5->E5_SITUACA) .And. AllTrim(SE5->E5_HISTOR) == AllTrim(cAutHist)
								RecLock("SE5",.F.)
								SE5->E5_XCHTRF 	:= cChaveEstorno
								SE5->(MsUnLock())
							Else
								cTextoErro += "Baixa nao vinculada no titulo origem " + SE1->E1_NUM + "/" + SE1->E1_PARCELA + CRLF
								lOk := .F.
								Exit
							EndIf
						EndIf

					EndIf

				End

				If !lOk
					Exit
				EndIf

				nValorBx	:= (cAliasOri)->E1_SALDO2

				// Fina070 sem erro nao garante saldo reduzido - reconfere no banco.
				SE1->(DbGoTo((cAliasOri)->RECSE1))

				If SE1->(Eof()) .Or. SE1->E1_SALDO >= nSaldoAnt
					cTextoErro+="O Fina070 nao acusou erro, mas o saldo do credito de origem " + cIdSE1 + ;
								" nao foi reduzido (saldo antes: " + Transform(nSaldoAnt, cPicVlr) + ;
								", saldo depois: " + Transform(If(SE1->(!Eof()), SE1->E1_SALDO, 0), cPicVlr) + ")." + CRLF + ;
								"Verifique a parametrizacao de motivo/forma de baixa (FS_MOTBXCR) no ambiente." + CRLF
					lOk := .F.
					Exit
				ElseIf Abs((nSaldoAnt - SE1->E1_SALDO) - nValorBx) > 0.01
					// Fina070 nao deu erro E reduziu o saldo, mas NAO pelo valor informado pelo
					// usuario (ex.: baixou o credito integralmente em vez de so o valor digitado -
					// era exatamente esse tipo de divergencia que passava batido antes, so
					// conferindo se o saldo caiu, sem conferir por QUANTO caiu).
					// Nao aceita como sucesso - aborta (rollback) em vez de gravar valor errado.
					cTextoErro+="O Fina070 baixou um valor DIFERENTE do informado no credito de origem " + cIdSE1 + ;
								" (valor informado: " + Transform(nValorBx, cPicVlr) + ;
								", valor efetivamente baixado: " + Transform(nSaldoAnt - SE1->E1_SALDO, cPicVlr) + ")." + CRLF + ;
								"Operacao abortada (rollback) para nao gravar um valor diferente do digitado. Verifique a parametrizacao de baixa parcial (forma de baixa/FS_MOTBXCR) no ambiente." + CRLF
					lOk := .F.
					Exit
				EndIf

				cTextoMens += "Cliente origem: " + SE1->(AllTrim(E1_CLIENTE) + "/" + AllTrim(E1_LOJA)) + " "
				cTextoMens += AllTrim(Posicione("SA1",1,xFilial("SA1")+SE1->(E1_CLIENTE+E1_LOJA),"A1_NOME")) + CRLF
				cTextoMens += "Titulo '" + SE1->(AllTrim(E1_PREFIXO)+" "+AllTrim(E1_NUM)+" "+AllTrim(E1_PARCELA)+" "+AllTrim(E1_TIPO)) + "' "
				cTextoMens += "no valor de " + AllTrim(Transform(nValorBx, cPicVlr)) + " baixado com sucesso." + CRLF

				If !Empty(StrTran(cHistExt,CRLF," ")) .And. aScan(aRecSE1,(cAliasOri)->RECSE1) = 0
					aAdd(aRecSE1,(cAliasOri)->RECSE1)
					RecLock("SE1",.F.)
					SE1->E1_HIST	:= PadR(StrTran(cHistExt,CRLF," "),GetSX3Cache("E1_HIST","X3_TAMANHO"))
					SE1->E1_XOBSJUT := IIf(Empty(SE1->E1_XOBSJUT),"",AllTrim(SE1->E1_XOBSJUT)+CRLF+CRLF) + AllTrim(cHistExt)
					SE1->(MsUnLock())
				EndIf
	
			EndIf

			(cAliasOri)->(DbSkip())

		End

	EndIf

	If lOk .And. nProcessados == 0
		cTextoErro += "Nenhum credito de origem estava efetivamente marcado (OK) no momento do processamento - nada foi baixado." + CRLF
		lOk := .F.
	EndIf

Return lOk

//-----------------------------------------------------------------------------
/*/{Protheus.doc} BaixaDest
Baixa (compensa) os titulos de Nota Fiscal marcados no Cliente/Loja de
destino, usando o credito transferido da origem, replicando o historico
expandido na(s) SE5 geradas no destino.
@type Function Static
@param cChaveEstorno, character, chave de agrupamento da transferencia
@author Odair Junior
@since 08/2026
@return logical, lOk, .T. se todos os titulos de destino marcados foram
compensados com sucesso
/*/
//-----------------------------------------------------------------------------
Static Function BaixaDest(cChaveEstorno as Character) as Logical
	Local aBaixa		as Array
	Local aLogErro		as Array
	Local cAutHist		as Character
	Local cIdSE1		as Character
	Local cMotBx		as Character
	Local lOk			as Logical
	Local nAux			as Numeric
	Local nProcessados	as Numeric
	Local nSaldoAnt		as Numeric
	Local nValorBx		as Numeric

	lOk			:= .T.
	cMotBx		:= SuperGetMV("FS_C012302",.F.,"TRF")
	nProcessados:= 0

	(cAliasDes)->(DbGoTop())
	While (cAliasDes)->(!Eof()) .And. lOk

		If (cAliasDes)->E1_SALDO2 > 0

			nProcessados++

			DbSelectArea("SE1")
			SE1->(DbSetOrder(1))
			SE1->(DbGoTo((cAliasDes)->RECSE1))

			If SE1->(Eof()) .Or. SE1->E1_SALDO <= 0
				cTextoErro += "Titulo de destino nao encontrado ou sem saldo: " + (cAliasDes)->E1_NUM + CRLF
				lOk := .F.
				Exit
			EndIf

			nValorBx 	:= (cAliasDes)->E1_SALDO2

			cIdSE1    	:= SE1->(E1_CLIENTE + "/" + E1_LOJA + " " + E1_PREFIXO + E1_NUM + E1_PARCELA + E1_TIPO)
			cAutHist	:= "TRANSFERENCIA CLIENTE: "+SE1->(E1_CLIENTE+'/'+E1_LOJA)
			cAutHist	+= " TITULO: "+SE1->(E1_PREFIXO+'-'+E1_NUM+'/'+E1_PARCELA)
			cAutHist	+= " TIPO: "+SE1->E1_TIPO
			nSaldoAnt 	:= SE1->E1_SALDO

			aBaixa	:= 	{	{"E1_FILIAL"	,SE1->E1_FILIAL		,Nil	},	;
							{"E1_PREFIXO"	,SE1->E1_PREFIXO	,Nil	},	;
				    		{"E1_NUM"		,SE1->E1_NUM		,Nil	},	;
				        	{"E1_PARCELA"	,SE1->E1_PARCELA	,Nil	},	;
				        	{"E1_TIPO"		,SE1->E1_TIPO		,Nil	},	;
				        	{"AUTMOTBX"		,cMotBx				,Nil	},	;
				        	{"AUTDTBAIXA"	,dDataBase			,Nil	},	;
				        	{"AUTDTCREDITO"	,dDataBase			,Nil	},	;
				        	{"AUTHIST"		,cAutHist			,Nil	},	;
				        	{"AUTJUROS"		,0					,Nil,.T.},	;
				        	{"AUTVALREC"	,nValorBx           ,Nil	}	}

			lMsErroAuto := .F.
			MSExecAuto({|x,y| Fina070(x,y)}, aBaixa, 3)

			If lMsErroAuto
				cTextoErro += "Erro na baixa do titulo de destino " + SE1->E1_NUM + "/" + SE1->E1_PARCELA + ":" + CRLF
				aLogErro := GetAutoGRLog()
				For nAux := 1 To Len(aLogErro)
					cTextoErro += aLogErro[nAux] + CRLF
				Next
				lOk := .F.
				Exit
			Else
				SE1->(DbGoTo((cAliasDes)->RECSE1))
				If  SE5->(E5_FILIAL+E5_PREFIXO+E5_NUMERO+E5_PARCELA+E5_TIPO+E5_CLIFOR+E5_LOJA) == SE1->(E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO+E1_CLIENTE+E1_LOJA) .And. ;
					SE5->E5_VALOR = nValorBx .And. SE5->E5_RECPAG == "R" .And. Empty(SE5->E5_SITUACA) .And. AllTrim(SE5->E5_HISTOR) == AllTrim(cAutHist)
					RecLock("SE5",.F.)
					SE5->E5_XCHTRF 	:= cChaveEstorno
					SE5->(MsUnLock())
				Else
					cTextoErro += "Baixa nao vinculada no titulo destino " + SE1->E1_NUM + "/" + SE1->E1_PARCELA + CRLF
					lOk := .F.
					Exit
				EndIf
			EndIf

			// Fina070 sem erro nao garante saldo reduzido - reconfere no banco.
			SE1->(DbGoTo((cAliasDes)->RECSE1))

			If SE1->(Eof()) .Or. SE1->E1_SALDO >= nSaldoAnt
				cTextoErro+="O Fina070 nao acusou erro, mas o saldo do titulo de destino " + cIdSE1 + ;
							" nao foi reduzido (saldo antes: " + Transform(nSaldoAnt, cPicVlr) + ;
							", saldo depois: " + Transform(If(SE1->(!Eof()), SE1->E1_SALDO, 0), cPicVlr) + ")." + CRLF + ;
							"Verifique a parametrizacao de motivo/forma de baixa (FS_MOTBXCR) no ambiente." + CRLF
				lOk := .F.
				Exit
			ElseIf Abs((nSaldoAnt - SE1->E1_SALDO) - nValorBx) > 0.01
				// Fina070 nao deu erro E reduziu o saldo, mas NAO pelo valor informado pelo
				// usuario (ex.: baixou o titulo integralmente em vez de so o valor digitado -
				// era exatamente esse tipo de divergencia que passava batido antes, so
				// conferindo se o saldo caiu, sem conferir por QUANTO caiu).
				// Nao aceita como sucesso - aborta (rollback) em vez de gravar valor errado.
				cTextoErro+="O Fina070 baixou um valor DIFERENTE do informado no titulo de destino " + cIdSE1 + ;
							" (valor informado: " + Transform(nValorBx, cPicVlr) + ;
							", valor efetivamente baixado: " + Transform(nSaldoAnt - SE1->E1_SALDO, cPicVlr) + ")." + CRLF + ;
							"Operacao abortada (rollback) para nao gravar um valor diferente do digitado. Verifique a parametrizacao de baixa parcial (forma de baixa/FS_MOTBXCR) no ambiente." + CRLF
				lOk := .F.
				Exit
			EndIf

			cTextoMens += "Cliente destino: " + SE1->(AllTrim(E1_CLIENTE) + "/" + AllTrim(E1_LOJA)) + " "
			cTextoMens += AllTrim(Posicione("SA1",1,xFilial("SA1")+SE1->(E1_CLIENTE+E1_LOJA),"A1_NOME")) + CRLF
			cTextoMens += "Titulo '" + SE1->(AllTrim(E1_PREFIXO)+" "+AllTrim(E1_NUM)+" "+AllTrim(E1_PARCELA)+" "+AllTrim(E1_TIPO)) + "' "
			cTextoMens += "no valor de " + AllTrim(Transform(nValorBx, cPicVlr)) + " baixado com sucesso." + CRLF

			If !Empty(StrTran(cHistExt,CRLF," "))
				RecLock("SE1",.F.)
				SE1->E1_HIST	:= PadR(StrTran(cHistExt,CRLF," "),GetSX3Cache("E1_HIST","X3_TAMANHO"))
				SE1->E1_XOBSJUT := IIf(Empty(SE1->E1_XOBSJUT),"",AllTrim(SE1->E1_XOBSJUT)+CRLF+CRLF) + AllTrim(cHistExt)
				SE1->(MsUnLock())
			EndIf

		EndIf

		(cAliasDes)->(DbSkip())

	End

	If lOk .And. nProcessados == 0
		cTextoErro += "Nenhum titulo de destino estava efetivamente marcado (OK) no momento do processamento - nada foi compensado." + CRLF
		lOk := .F.
	EndIf

Return lOk

//-----------------------------------------------------------------------------
/*/{Protheus.doc} MontGridE
Monta a lista de movimentacoes de ORIGEM (baixas do(s) credito(s) que
efetivamente geraram a transferencia, valor por valor) ligadas a uma chave
de agrupamento, para exibicao/selecao no estorno (DlgSelEst). 
@type Function Static
@author Odair Junior
@since 09/2026
@history 16/10/2026	,Plinio Ribeiro	,MIT031
@param aParams,	Array,	{cChaveEstorno, Codigo Cliente, Loja Cliente, Prefixo, Numero, Parcela, Tipo}
@return aRet, 	Array	
/*/
//-----------------------------------------------------------------------------
Static Function MontGridE(aParams as Array) as Array

	Local aArea		as Array
	Local aChave	as Array
	Local aRet		as Array
	Local cAlias    as Character
	Local cQuery	as Character
	Local nI		as Numeric

	aArea	:= FWGetArea()
	aChave	:= {}
	aRet 	:= {}

	cQuery	:= "SELECT SE5.E5_FILIAL, SE5.E5_PREFIXO, SE5.E5_NUMERO, SE5.E5_PARCELA, SE5.E5_TIPO, SE5.E5_CLIFOR, SE5.E5_LOJA,"
	cQuery 	+= "       SA1.A1_NOME, SE5.E5_DATA, SE5.E5_VALOR, SE5.E5_HISTOR, SE5.E5_XCHTRF, SE5.R_E_C_N_O_ RECSE5"
	cQuery	+= "  FROM " + RetSqlName("SE5") + " SE5"
	cQuery	+= " INNER JOIN " + RetSqlName("SA1") + " SA1"
	cQuery  += "    ON SA1.D_E_L_E_T_ = ' ' AND SA1.A1_FILIAL = '" + xFilial("SA1") + "'"
	cQuery 	+= "   AND SA1.A1_COD = SE5.E5_CLIFOR AND SA1.A1_LOJA = SE5.E5_LOJA"
	cQuery 	+= " WHERE SE5.D_E_L_E_T_ = ' ' AND SE5.E5_FILIAL = '" + xFilial("SE5") + "'"
	cQuery 	+= "   AND SE5.E5_TIPODOC <> 'ES' AND SE5.E5_SITUACA <> 'C'" 

	If !Empty(aParams[1])
		cQuery 	+= " AND SE5.E5_XCHTRF  = '" + aParams[1] + "'"
	Else
		cQuery 	+= " AND SE5.E5_XCHTRF <> ' '"
	EndIf
	If !Empty(aParams[2])
		cQuery 	+= " AND SE5.E5_CLIFOR  = '" + aParams[2] + "'"
	EndIf
	If !Empty(aParams[3])
		cQuery 	+= " AND SE5.E5_LOJA    = '" + aParams[3] + "'"
	EndIf
	If !Empty(aParams[4])
		cQuery 	+= " AND SE5.E5_PREFIXO = '" + aParams[4] + "'"
	EndIf
	If !Empty(aParams[5])
		cQuery 	+= " AND SE5.E5_NUMERO  = '" + aParams[5] + "'"
	EndIf
	If !Empty(aParams[6])
		cQuery 	+= " AND SE5.E5_PARCELA = '" + aParams[6] + "'"
	EndIf
	If !Empty(aParams[7])
		cQuery 	+= " AND SE5.E5_TIPO    = '" + aParams[7] + "'"
	EndIf

	cAlias	:= MPSysOpenQuery(ChangeQuery(cQuery))

	TCSetField(cAlias,"E5_DATA","D",8,0)

	While (cAlias)->(!Eof())

		If aScan(aChave,(cAlias)->E5_XCHTRF) = 0
			aAdd(aChave,(cAlias)->E5_XCHTRF)
		EndIf
	
		aAdd(aRet,	{	(cAlias)->E5_FILIAL,	;		// 01
						(cAlias)->E5_CLIFOR,	;		// 02
						(cAlias)->E5_LOJA,		;		// 03
						(cAlias)->A1_NOME,		;		// 04
						(cAlias)->E5_PREFIXO,	;		// 05
						(cAlias)->E5_NUMERO,	;		// 06
						(cAlias)->E5_PARCELA,	;		// 07
						(cAlias)->E5_TIPO,		;		// 08
						(cAlias)->E5_DATA,		;		// 09
						(cAlias)->E5_VALOR,		;		// 10
						(cAlias)->E5_HISTOR,	;		// 11
						(cAlias)->E5_XCHTRF,	;		// 12
						(cAlias)->RECSE5		}	)	// 13

		(cAlias)->(DbSkip())

	End

	(cAlias)->(DbCloseArea())

	If Empty(aParams[1]) .And. !Empty(aChave)

		cAlias 	:= ""
		For nI  :=1 To Len(aChave)
			cAlias += "'" + aChave[nI] + "',"
		Next
		cAlias	:= Left(cAlias,Len(cAlias)-1)

		cQuery	:= "SELECT SE5.E5_FILIAL, SE5.E5_PREFIXO, SE5.E5_NUMERO, SE5.E5_PARCELA, SE5.E5_TIPO, SE5.E5_CLIFOR, SE5.E5_LOJA,"
		cQuery 	+= "       SA1.A1_NOME, SE5.E5_DATA, SE5.E5_VALOR, SE5.E5_HISTOR, SE5.E5_XCHTRF, SE5.R_E_C_N_O_ RECSE5"
		cQuery	+= "  FROM " + RetSqlName("SE5") + " SE5"
		cQuery	+= " INNER JOIN " + RetSqlName("SA1") + " SA1"
		cQuery  += "    ON SA1.D_E_L_E_T_ = ' ' AND SA1.A1_FILIAL = '" + xFilial("SA1") + "'"
		cQuery 	+= "   AND SA1.A1_COD = SE5.E5_CLIFOR AND SA1.A1_LOJA = SE5.E5_LOJA"
		cQuery 	+= " WHERE SE5.D_E_L_E_T_ = ' ' AND SE5.E5_FILIAL = '" + xFilial("SE5") + "'"
		cQuery 	+= "   AND SE5.E5_TIPODOC <> 'ES' AND SE5.E5_SITUACA <> 'C'" 
		cQuery 	+= "   AND SE5.E5_XCHTRF  IN (" + cAlias + ")"

		cAlias	:= MPSysOpenQuery(ChangeQuery(cQuery))

		TCSetField(cAlias,"E5_DATA","D",8,0)

		While (cAlias)->(!Eof())

			If aScan(aRet, 	{|x|x[13]==(cAlias)->RECSE5}) = 0

				aAdd(aRet,	{	(cAlias)->E5_FILIAL,	;		// 01
								(cAlias)->E5_CLIFOR,	;		// 02
								(cAlias)->E5_LOJA,		;		// 03
								(cAlias)->A1_NOME,		;		// 04
								(cAlias)->E5_PREFIXO,	;		// 05
								(cAlias)->E5_NUMERO,	;		// 06
								(cAlias)->E5_PARCELA,	;		// 07
								(cAlias)->E5_TIPO,		;		// 08
								(cAlias)->E5_DATA,		;		// 09
								(cAlias)->E5_VALOR,		;		// 10
								(cAlias)->E5_HISTOR,	;		// 11
								(cAlias)->E5_XCHTRF,	;		// 12
								(cAlias)->RECSE5		}	)	// 13

			EndIf

			(cAlias)->(DbSkip())

		End

		(cAlias)->(DbCloseArea())

	EndIf

	FWRestArea(aArea)

	If !Empty(aRet)
		aSort(aRet,,,{|x,y|DTOS(x[9])+x[11]+x[5]+x[6]+x[7]+x[8]<DTOS(y[9])+y[11]+y[5]+y[6]+y[7]+y[8]})
	EndIf

Return aRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} SetFldsE
Estrutura da tabela temporaria do browse de selecao do estorno
(DlgSelEst) - uma linha por movimentacao de ORIGEM encontrada
(MontGridE).
@type Function Static
@author Odair Junior
@since 09/2026
@return array, aRet, estrutura de campos (aStruct) para o FWTemporaryTable
do browse de selecao do estorno
/*/
//-----------------------------------------------------------------------------
Static Function SetFldsE() as Array
	Local aRet as Array

	aRet := {}

	aAdd(aRet, {"OK"		, "C", 02, 0})
	aAdd(aRet, {"ES_FILIAL"	, "C", GetSx3Cache("E5_FILIAL"	,"X3_TAMANHO"), 0})
	aAdd(aRet, {"ES_PREFIXO", "C", GetSx3Cache("E5_PREFIXO"	,"X3_TAMANHO"), 0})
	aAdd(aRet, {"ES_NUMERO"	, "C", GetSx3Cache("E5_NUMERO"	,"X3_TAMANHO"), 0})
	aAdd(aRet, {"ES_PARCELA", "C", GetSx3Cache("E5_PARCELA"	,"X3_TAMANHO"), 0})
	aAdd(aRet, {"ES_TIPO"  	, "C", GetSx3Cache("E5_TIPO"   	,"X3_TAMANHO"), 0})
	aAdd(aRet, {"ES_CLIENTE", "C", GetSx3Cache("E5_CLIFOR"	,"X3_TAMANHO"), 0})
	aAdd(aRet, {"ES_LOJA"  	, "C", GetSx3Cache("E5_LOJA"   	,"X3_TAMANHO"), 0})
	aAdd(aRet, {"ES_NOME"  	, "C", GetSx3Cache("A1_NOME"   	,"X3_TAMANHO"), 0})
	aAdd(aRet, {"ES_DATA"  	, "D", GetSx3Cache("E5_DATA"   	,"X3_TAMANHO"), 0})
	aAdd(aRet, {"ES_VALOR" 	, "N", GetSx3Cache("E5_VALOR"  	,"X3_TAMANHO"), 2})
	aAdd(aRet, {"ES_HISTOR"	, "C", GetSx3Cache("E5_HISTOR" 	,"X3_TAMANHO"), 0})
	aAdd(aRet, {"ES_XCHTRF"	, "C", GetSx3Cache("E5_XCHTRF" 	,"X3_TAMANHO"), 0})
	aAdd(aRet, {"RECSE5"	, "N", 20, 0})

Return aRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} CriaColE
Monta as colunas exibidas no FWMarkBrowse de selecao do estorno.
Usa cAliasEst (Private, declarada em DlgSelEst) no macro da coluna.
@type Function Static
@author Odair Junior
@since 09/2026
@return array, aColunas, colunas (FWBrwColumn) do FWMarkBrowse de selecao
do estorno
/*/
//-----------------------------------------------------------------------------
Static Function CriaColE() as Array

	Local aColunas as Array
	Local aEstrut  as Array
	Local nAtual   as Numeric
	Local oColumn  as Object

	aColunas := {}
	aEstrut  := {}

	aAdd(aEstrut, {"ES_FILIAL"	,"Filial"	,"C" ,GetSx3Cache("E5_FILIAL" ,"X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"ES_PREFIXO"	,"Prefixo"	,"C" ,GetSx3Cache("E5_PREFIXO","X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"ES_NUMERO"	,"Numero"	,"C", GetSx3Cache("E5_NUMERO" ,"X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"ES_PARCELA"	,"Parcela"	,"C", GetSx3Cache("E5_PARCELA","X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"ES_TIPO"	,"Tipo"		,"C", GetSx3Cache("E5_TIPO"   ,"X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"ES_CLIENTE"	,"Cliente"	,"C" ,GetSx3Cache("E5_CLIFOR" ,"X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"ES_LOJA"  	,"Loja"		,"C" ,GetSx3Cache("E5_LOJA"   ,"X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"ES_NOME"  	,"Nome"		,"C" ,GetSx3Cache("A1_NOME"   ,"X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"ES_DATA" 	,"Data"		,"D", GetSx3Cache("E5_DATA"   ,"X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"ES_VALOR" 	,"Valor"	,"N", GetSx3Cache("E5_VALOR"  ,"X3_TAMANHO"), 2, cPicVlr})
	aAdd(aEstrut, {"ES_HISTOR"	,"Historico","C", GetSx3Cache("E5_HISTOR" ,"X3_TAMANHO"), 0, ""})
	aAdd(aEstrut, {"ES_XCHTRF" 	,"Chave"	,"C", GetSx3Cache("E5_XCHTRF" ,"X3_TAMANHO"), 0, ""})

	For nAtual := 1 To Len(aEstrut)
		oColumn := FWBrwColumn():New()
		oColumn:SetData(&("{|| " + cAliasEst + "->" + aEstrut[nAtual][1] + "}"))
		oColumn:SetTitle(aEstrut[nAtual][2])
		oColumn:SetType(aEstrut[nAtual][3])
		oColumn:SetSize(aEstrut[nAtual][4])
		oColumn:SetDecimal(aEstrut[nAtual][5])
		oColumn:SetPicture(aEstrut[nAtual][6])
		aAdd(aColunas, oColumn)
	Next

Return aColunas

//-----------------------------------------------------------------------------
/*/{Protheus.doc} DlgSelEst
Exibe um FWMarkBrowse com as movimentacoes de ORIGEM (valor efetivamente
transferido) encontradas para a chave de agrupamento, para o usuario marcar
(clique simples no checkbox da coluna OK - marcacao NATIVA do FWMarkBrowse,
sem SetCustomMarkRec) quantas quiser estornar de uma vez, ja que uma chave
pode ter mais de uma movimentacao. A leitura das linhas marcadas compara o
campo OK contra oMarkBrowse:Mark() - nao contra um literal fixo "X", que e
o valor que o FWMarkBrowse realmente grava na marcacao.
Nenhuma linha vem marcada por padrao. Movimentacoes que nao podem ser
estornadas automaticamente aparecem com o motivo na coluna Situacao; se o
usuario confirmar com alguma delas marcada, ou sem marcar nada, avisa e
mantem a tela aberta ate a selecao ficar valida ou o usuario cancelar.
@type Function Static
@param aGrid, array, retorno de MontGridE(cChaveEstorno)
@author Odair Junior
@since 09/2026
@history 16/10/2026	,Plinio Ribeiro	,MIT031
@return array, aSel, subconjunto de aGrid com as linhas marcadas pelo
usuario, ou {} se o usuario cancelou ou nao marcou nada
/*/
//-----------------------------------------------------------------------------
Static Function DlgSelEst(aGrid as Array) as Array

	Local aSel			as Array
	Local aSize			as Array
	Local cMarca		as Character
	Local nI			as Numeric

	Local oDlgEst		as Object
	Local oFontEst		as Object
	Local oFontSub		as Object
	Local oFWLayer		as Object
	Local oMarkEst		as Object
	Local oPanelUp		as Object
	Local oPanelMid		as Object
	Local oTempEst		as Object

	Private cAliasEst	:= GetNextAlias()
	Private cSelKey		:= ""

	Private lOperBaixaNF:= .F.

	Private nEscDown 	:= 0  // pixels reais por unidade logica do @...SAY/GET (capturado na 1a AjustaDown)

	Private oPanelDown	as Object
	Private oMemoHist	as Object
	Private oGVlOri		as Object
	Private oGVlDes		as Object

	oTempEst:=FWTemporaryTable():New(cAliasEst)
	oTempEst:SetFields(SetFldsE())
	oTempEst:Create()

	For nI := 1 To Len(aGrid)
		RecLock(cAliasEst, .T.)
		(cAliasEst)->OK        	:= "  " // nada vem pre-marcado - usuario marca (clique) so o que quer estornar
		(cAliasEst)->ES_FILIAL	:= aGrid[nI][01]
		(cAliasEst)->ES_CLIENTE	:= aGrid[nI][02]
		(cAliasEst)->ES_LOJA	:= aGrid[nI][03]
		(cAliasEst)->ES_NOME	:= aGrid[nI][04]
		(cAliasEst)->ES_PREFIXO	:= aGrid[nI][05]
		(cAliasEst)->ES_NUMERO	:= aGrid[nI][06]
		(cAliasEst)->ES_PARCELA	:= aGrid[nI][07]
		(cAliasEst)->ES_TIPO	:= aGrid[nI][08]
		(cAliasEst)->ES_DATA	:= aGrid[nI][09]
		(cAliasEst)->ES_VALOR	:= aGrid[nI][10]
		(cAliasEst)->ES_HISTOR	:= aGrid[nI][11]
		(cAliasEst)->ES_XCHTRF  := aGrid[nI][12]
		(cAliasEst)->RECSE5  	:= aGrid[nI][13]
		(cAliasEst)->(MsUnLock())
	Next nI

	aSel		:= {}
	aSize 		:= FWGetDialogSize(oMainWnd)
	oFontEst	:= TFont():New("Tahoma", , -14)
	oFontSub	:= TFont():New("Tahoma", , -12, , .T.)

	oDlgEst := MSDialog():New(aSize[1], aSize[2], aSize[3], aSize[4], "F0123002 - Estorno das transferencias de Creditos", , , , nOr(WS_VISIBLE, WS_POPUP), , , , , .T., , , , .F.)

	oFWLayer:=FWLayer():New()
	oFWLayer:Init(oDlgEst, .F., .T.)
	oFWLayer:AddLine("UP"  , 09, .T.)
	oFWLayer:AddLine("MID" , 70, .T.)
	oFWLayer:AddLine("DOWN", 21, .T.)

	oPanelUp   := oFWLayer:GetlinePanel("UP")
	oPanelMid  := oFWLayer:GetlinePanel("MID")
	oPanelDown := oFWLayer:GetlinePanel("DOWN")
	
	TButton():New(005, 005, "Confirmar Selecao"	, oPanelUp,	{|| ConfEst(oDlgEst)			}, 80, 20, , , .F., .T., .F., , .F., , , .F.)
	TButton():New(005, 090, "Cancelar"          , oPanelUp, {|| nVlOrigem := 0,oDlgEst:End()}, 80, 20, , , .F., .T., .F., , .F., , , .F.)

	oMarkEst:=FWMarkBrowse():New()
	oMarkEst:SetAlias(cAliasEst)
	oMarkEst:SetIgnoreARotina(.T.)
	oMarkEst:SetMenuDef("MenuDef")
	oMarkEst:DisableSeek()
	oMarkEst:DisableFilter()
	oMarkEst:DisableConfig()
	oMarkEst:DisableReport()
	oMarkEst:DisableSaveConfig()
	oMarkEst:SetFontBrowse(oFontEst)
	oMarkEst:SetFieldMark("OK")
	oMarkEst:SetAfterMark({||ValidKey(oMarkEst)})
	oMarkEst:SetAllMark({||.F.})
	oMarkEst:SetInvert(.F.)
	oMarkEst:SetTemporary(.T.)
	oMarkEst:SetColumns(CriaColE())
	oMarkEst:SetOwner(oPanelMid)
	oMarkEst:Activate()

	@ 005, 010 SAY oSayHist PROMPT "Justificativa do estorno:" 	SIZE 200, 010	PIXEL OF oPanelDown	FONT oFontSub
	@ 017, 010 GET oMemoHist VAR cHistExt MEMO 					SIZE 480, 055	PIXEL OF oPanelDown

	@ 005, 500 SAY oSayOri PROMPT "Subtotal Origem:"  			SIZE 150, 010 	PIXEL OF oPanelDown	FONT oFontSub
	@ 017, 500 MSGET oGVlOri VAR nVlOrigem  PICTURE cPicVlr 	SIZE 150, 012 	PIXEL OF oPanelDown	WHEN .F. 	

	@ 033, 500 SAY oSayDes PROMPT "Subtotal Destino:" 			SIZE 150, 010 	PIXEL OF oPanelDown	FONT oFontSub
	@ 045, 500 MSGET oGVlDes VAR nVlDestino PICTURE cPicVlr 	SIZE 150, 012 	PIXEL OF oPanelDown	WHEN .F.

	oDlgEst:bResized := {||RecalcResize(oDlgEst:bResized)}

	AjustaDown()

	ACTIVATE MSDIALOG oDlgEst CENTERED

	If nVlOrigem > 0 .And. !Empty(cSelKey) .And. !Empty(StrTran(cHistExt,CRLF," "))
		cMarca 	:= AllTrim(oMarkEst:Mark())
		(cAliasEst)->(DbGoTop())
		While (cAliasEst)->(!Eof())
			If AllTrim((cAliasEst)->OK) == cMarca
				aAdd(aSel, 	{	(cAliasEst)->ES_FILIAL,	;		// 01
								(cAliasEst)->ES_CLIENTE,;		// 02
								(cAliasEst)->ES_LOJA,	;		// 03
								(cAliasEst)->ES_NOME,	;		// 04
								(cAliasEst)->ES_PREFIXO,;		// 05
								(cAliasEst)->ES_NUMERO,	;		// 06
								(cAliasEst)->ES_PARCELA,;		// 07
								(cAliasEst)->ES_TIPO,	;		// 08
								(cAliasEst)->ES_DATA,	;		// 09
								(cAliasEst)->ES_VALOR,	;		// 10
								(cAliasEst)->ES_HISTOR,	;		// 11
								(cAliasEst)->ES_XCHTRF,	;		// 12
								(cAliasEst)->RECSE5		}	)	// 13
			EndIf
			(cAliasEst)->(DbSkip())
		End
	EndIf

	oMarkEst:DeActivate()

	If Select(cAliasEst) > 0
		(cAliasEst)->(DbCloseArea())
	EndIf

	oTempEst:Delete()

Return aSel

/*/{Protheus.doc} ConfEst
Validacao na Confirmacao do Estorno das Transferências
@type  	Static Function
@author	Plinio Ribeiro
@since 	17/10/2026
/*/
Static Function ConfEst(oDlgEst)

	If nVlOrigem = 0 .Or. Empty(cSelKey)
		FWAlertWarning("Nenhuma movimentacao marcada para estorno.", "ATENÇÃO")
	ElseIf Empty(StrTran(cHistExt,CRLF," "))
		FWAlertWarning("Justificativa não preenchida.", "ATENÇÃO")
	Else
		oDlgEst:End()
	EndIf

Return

/*/{Protheus.doc} ValidKey
Validacao da Chave de estorno na marcacao do Browse
@type  	Static Function
@author	Plinio Ribeiro
@since 	16/10/2026
/*/
Static Function ValidKey(oMark)

    Local cTable	:= oMark:oBrowse:cAlias
	Local cMarca  	:= oMark:Mark()
	Local lMarca	:= (cTable)->OK == cMarca
	Local nRegES	:= (cTable)->(RecNo())

    If Empty(cSelKey)
		cSelKey	:= (cTable)->ES_XCHTRF
    EndIf 

    If cSelKey	== (cTable)->ES_XCHTRF

		(cTable)->(DbGoTop())

		While (cTable)->(!Eof())
		
    		If (cTable)->ES_XCHTRF == cSelKey

				RecLock(cTable,.F.)
				(cTable)->OK := IIf(lMarca,cMarca,"  ")
				(cTable)->(MsUnLock())

				SE5->(DbGoTo((cTable)->RECSE5))
				If SE5->E5_RECPAG == "P"
					nVlOrigem += (cTable)->ES_VALOR * IIf(lMarca,1,-1)
				ElseIf SE5->E5_RECPAG == "R"
					nVlDestino += (cTable)->ES_VALOR * IIf(lMarca,1,-1)
				EndIf

			EndIf

			(cTable)->(DbSkip())

		End

		(cTable)->(DbGoTo(nRegES))

        If nVlOrigem == 0
            cSelKey := ""
        EndIf

		oMark:oBrowse:Refresh()

    ElseIf (cTable)->OK == cMarca

        MsgAlert("Já existe(m) movimento(s) marcado(s)" + CRLF + CRLF + "Chave: <b>" + cSelKey + "</b>" ,"ATENÇÃO")

        RecLock(cTable,.F.)
        (cTable)->OK := "  "
        (cTable)->(MsUnLock())

    EndIf

Return


//-----------------------------------------------------------------------------
/*/{Protheus.doc} F0123002
Estorna, a partir da chave de agrupamento, a(s) movimentacao(oes) de
ORIGEM (baixa(s) do(s) credito(s) que efetivamente geraram a transferencia,
valor por valor) que o usuario selecionar (DlgSelEst). O titulo de
destino (Adiantamento gerado, ou NF compensada) nao aparece como linha
separada - e desfeito automaticamente, por inteiro, junto com qualquer
movimentacao de origem estornada.
@type Function User
@type function
@author Odair Junior
@since 08/2026
@history 16/10/2026	,Plinio Ribeiro	,MIT031
@param cChaveEstorno, character, chave de agrupamento gravada no momento
       da transferencia.
@return logical, lOk, .T. se o estorno foi realizado com sucesso; .F. se
cancelado ou se houve erro
/*/
//-----------------------------------------------------------------------------
User Function F0123002(cChaveEstorno as Character) as Logical
	
	Local aArea			as Array
	Local aGridEst		as Array
	Local aPergsEst		as Array
	Local aRetEst		as Array
	Local aSelEst		as Array

	Local lErro			as Logical

	Private cPastaErro  := "C:\TOTVS_LOG\"
	Private cNomeErro   := "F0123002_Estorno_" + dToS(Date()) + "_" + StrTran(Time(), ":", "-") + ".txt"
	Private cTextoErro  := ""
	Private cTextoMens	:= ""

	Private cHistExt	:= ""
	Private nVlOrigem	:= 0
	Private nVlDestino	:= 0

	aArea 	:= FWGetArea()
	cPicVlr := PesqPict("SE1", "E1_VALOR")

	// Sem parametro (chamada direta pelo menu): pede a chave via ParamBox, ou
	// os dados do titulo (Cliente/Loja/Prefixo/Numero/Parcela/Tipo) como
	// alternativa, para quem nao tem a chave em maos. Chamada programatica
	// (ex.: outra rotina passando a chave) continua funcionando normalmente,
	// sem exibir esta tela.

	If Empty(cChaveEstorno)

		aPergsEst := {}
		aAdd(aPergsEst, {1, "Chave Agrupamento"	, Space(36)									   , "", ".T.", ""   , ".T.",113, .F.})	//01
		aAdd(aPergsEst, {1, "Cliente"			, Space(GetSx3Cache("E1_CLIENTE","X3_TAMANHO")), "", ".T.", "SA1", ".T.", 40, .F.})	//02
		aAdd(aPergsEst, {1, "Loja"				, Space(GetSx3Cache("E1_LOJA"   ,"X3_TAMANHO")), "", ".T.", ""   , ".T.", 15, .F.})	//03
		aAdd(aPergsEst, {1, "Prefixo"			, Space(GetSx3Cache("E1_PREFIXO","X3_TAMANHO")), "", ".T.", ""   , ".T.", 15, .F.})	//04
		aAdd(aPergsEst, {1, "Numero"			, Space(GetSx3Cache("E1_NUM"    ,"X3_TAMANHO")), "", ".T.", ""   , ".T.", 40, .F.})	//05
		aAdd(aPergsEst, {1, "Parcela"			, Space(GetSx3Cache("E1_PARCELA","X3_TAMANHO")), "", ".T.", ""   , ".T.", 15, .F.})	//06
		aAdd(aPergsEst, {1, "Tipo"				, Space(GetSx3Cache("E1_TIPO"   ,"X3_TAMANHO")), "", ".T.", "05" , ".T.", 15, .F.})	//07

		If !ParamBox(aPergsEst, "Filtro", @aRetEst, , ,.T.,0,0, , ,.F.,.F.)
			FWRestArea(aArea)
			Return .F.
		EndIf

		cChaveEstorno := AllTrim(aRetEst[1])

	Else
		aRetEst := {cChaveEstorno, "", "", "", "", "", ""}
	EndIf

	If Empty(aRetEst[1]+aRetEst[2]+aRetEst[5])
		FWAlertWarning("Preencha algum dos campos:"+CRLF+"Chave Agrupamento"+CRLF+"Cliente e/ou Numero", "Filtro inválido")
		FWRestArea(aArea)
		Return .F.
	EndIf

	aGridEst := MontGridE(aRetEst)

	If Len(aGridEst) == 0
		FWAlertWarning("Nenhuma movimentacao de origem encontrada para os filtros informados.", "ATENÇÃO")
		FWRestArea(aArea)
		Return .F.
	EndIf

	// Usuario confirma, uma a uma, quais movimentacoes de origem (valor
	// efetivamente transferido) deseja estornar. Retorna {} se nao
	// selecionou nenhuma.
	aSelEst := DlgSelEst(aGridEst)

	If !(lErro := Len(aSelEst) == 0)
		If !(lErro := !FWAlertYesNo("Confirma o estorno da(s) " + cValToChar(Len(aSelEst)) + " Transferência(s)?" + ;
			CRLF + CRLF + "Valor total do estorno: " + AllTrim(Transform(nVlOrigem, cPicVlr)), "F0123002"))
			FWMsgRun(, {|oSay| lErro := ExecEstor(oSay, aSelEst)}, "Processando o estorno", "Aguarde...")
			If !Empty(cTextoErro)
				MemoWrite(cPastaErro + cNomeErro, cTextoErro)
			EndIf
			If lErro
				FWAlertError(cTextoErro + CRLF + "Nenhuma alteracao foi efetivada (rollback efetuado).", "Erro no Estorno")
			Else
				FWAlertSuccess("Estorno realizado com sucesso. Saldo original recomposto no cliente de origem.", "MENSAGEM")
			EndIf
		EndIf
	EndIf

	FWRestArea(aArea)

Return !lErro

//-----------------------------------------------------------------------------
/*/{Protheus.doc} ListaHistB
Monta as linhas do browse da aba "Historico": para cada baixa (SE5) com
chave de agrupamento do titulo de origem informado.
Valor/Data exibidos sao os da baixa de origem (E5_VALOR/E5_DATA).
@type Function Static
@param cPrefixo, cNum, cParcela, cTipo - chave do titulo de origem (SE1/SE5)
@author Odair Junior
@since 09/2026
@return array, aRet, uma linha por movimentacao: {E1_CLIENTE, E1_LOJA,
E1_PREFIXO, E1_TIPO, E1_PARCELA, E1_NUM, nValor, dData, nRecSE5}
/*/
//-----------------------------------------------------------------------------
Static Function ListaHistB(cPrefixo as Character, cNum as Character, cParcela as Character, cTipo as Character) as Array

	Local aRet		as Array
	Local cAlias	as Character
	Local cQuery	as Character

	aRet := {}

	cQuery 	:= "SELECT E5_CLIFOR, E5_LOJA, E5_PREFIXO, E5_NUMERO, E5_PARCELA, E5_TIPO, "
	cQuery	+= "E5_DATA, E5_VALOR, E5_HISTOR, E5_XCHTRF, R_E_C_N_O_ RECSE5 "
	cQuery	+= "FROM" + RetSqlName("SE5") + " "
	cQuery 	+= "WHERE D_E_L_E_T_  = ? AND E5_FILIAL   = ? "
	cQuery 	+= "  AND E5_PREFIXO  = ? AND E5_NUMERO   = ? AND E5_PARCELA = ? AND E5_TIPO = ? "
	cQuery 	+= "  AND E5_TIPODOC <> ? AND E5_SITUACA <> ? AND E5_XCHTRF <> ? "
	cQuery 	+= "ORDER BY E5_DATA, E5_HISTOR, E5_PREFIXO, E5_NUMERO, E5_PARCELA, E5_TIPO"
	
	cQuery 	:= ChangeQuery(cQuery)

	cAlias 	:= MPSysOpenQuery(cQuery,,,,{' ',xFilial("SE5"),cPrefixo,cNum,cParcela,cTipo,'ES','C',' '})

	TCSetField(cAlias,"E5_DATA","D",8,0)

	While (cAlias)->(!Eof())
		aAdd(aRet,	{  	(cAlias)->E5_CLIFOR,	;		// 01
						(cAlias)->E5_LOJA,		;		// 02
						(cAlias)->E5_PREFIXO,	;		// 03
						(cAlias)->E5_TIPO,		;		// 04
						(cAlias)->E5_PARCELA,	;		// 05
						(cAlias)->E5_NUMERO,	;		// 06
						(cAlias)->E5_VALOR,		;		// 07
						(cAlias)->E5_DATA,		;		// 08
						(cAlias)->E5_HISTOR, 	;		// 09
						(cAlias)->E5_XCHTRF, 	;		// 10
						(cAlias)->RECSE5 		}	)	// 11
		(cAlias)->(DbSkip())
	End
	
	(cAlias)->(DbCloseArea())

Return aRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} LoadTemp
Efetua a carga da tabela temporaria atraves de um unico INSERT INTO ...
SELECT (monta o INSERT com os campos de aFields e o SELECT ja pronto,
recebido em cQuery/aBindParam), no lugar de abrir a query num alias e
percorrer linha a linha com RecLock (bem mais rapido para volumes grandes).

@type   Function Static
@param  aFields, array, campos da tabela temporaria (aStruct, ex.: SetFields("ORI"))
@param  cTableName, character, nome real da tabela temporaria (oTempTable:GetRealName())
@param  cQuery, character, SELECT ja montado pelo chamador, com binds "?"
        (o SELECT deve retornar as colunas na MESMA ORDEM de aFields)
@param  aBindParam, array, valores dos binds, na mesma ordem dos "?" da query
@param  lLoadGrid, logical, .T. = INSERT so com os campos de aFields (padrao
        usado por PopulaOri/PopulaDes); .F. = inclui tambem as colunas
        fixas OK, ORDEM, RECNO antes dos campos de aFields
@author Odair Junior
@since  09/09/2026
/*/
Static Function LoadTemp(aFields As Array, cTableName As Character, cQuery As Character, aBindParam As Array,lLoadGrid As Logical, cAlias As Character)
	Local cFields   as Character
	Local cInsert   as Character
	Local nSQLError as Numeric

	Default lLoadGrid := .F.

	cFields := ""

	AEval(aFields, {|field| cFields += "," + field[1]})
	cFields := SubStr(cFields, 2)

	cInsert     := " INSERT INTO " + cTableName
	cInsert     += " (" + cFields + ") "
	cInsert     += FormatBind(cQuery, aBindParam)
	nSQLError   := TCSQLExec(cInsert)

	If nSQLError < 0
		FWAlertError("Erro ao tentar obter dados do processo de " + IIF(FwIsInCallStack('POPULAORI'), "ORIGEM", "DESTINO") + ". " + CRLF +  ;
		"Tente novamente com outros parametros e caso o erro persista, contate o administrador do sistema.", "F0123001 - LoadTemp")
	EndIf

	DbSelectArea(cAlias)
	(cAlias)->(DbGoTop())

Return Nil

//-----------------------------------------------------------------------------
/*/{Protheus.doc} FormatBind
Substitui, na ordem em que aparecem, cada bind "?" de cQuery pelo valor
literal (escapado) correspondente em aBindParam. Usado pelo LoadTemp porque,
diferente do MPSysOpenQuery, o TCSQLExec nao aceita array de bind - so
recebe a instrucao SQL final como texto.
@type Function Static
@param cQuery, character, query com binds "?"
@param aBindParam, array, valores na mesma ordem dos "?" de cQuery
@author Odair Junior
@since 09/09/2026
@return character, cRet, cQuery com os binds substituidos pelos literais
/*/
Static Function FormatBind(cQuery As Character, aBindParam As Array) As Character
	Local cRest as Character
	Local cRet  as Character
	Local nI    as Numeric
	Local nPos  as Numeric

	cRet  := ""
	cRest := cQuery
	nI    := 0

	While (nPos := At("?", cRest)) > 0
		nI++
		cRet  += SubStr(cRest, 1, nPos - 1)
		cRet  += "'" + StrTran(cValToChar(aBindParam[nI]), "'", "''") + "'"
		cRest := SubStr(cRest, nPos + 1)
	EndDo
	cRet += cRest

Return cRet
