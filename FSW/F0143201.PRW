#Include "Totvs.ch"
#Include "PRTopDef.ch"
#Include "FWMVCDef.ch"

static cPicVlr := PesqPict("SE1", "E1_VALOR") as character //@E 9,999,999,999,999.99
static cPicQtd := "999,999" as character //@E 9,999,999,999,999.99
//-----------------------------------------------------------------------------
/*/{Protheus.doc} F0143201
Programa desenvolvido para realizar baixa CR em massa por lote
no Contas a Receber.
@type function
@author Edson Bella - TOTVS
@since 03/12/2025
@history Edson Bella - TOTVS- 20/10/2026 - Correção chamado 000881, erro de cálculo de movimento 
ao selecionar todos os titulos de uma vez do Contas a Receber.
@history Edson Bella - TOTVS- 10/11/2026 - Movimento bancário de crédito gerado pelo FINA100 passa a 
gravar E5_ORIGEM/FK5_ORIGEM = F0143201 (nome do programa), a pedido do cliente.
@history Edson Bella - TOTVS- 12/11/2026 - MIT031 (GAP017) - Motivo de Baixa (F7G) informado na tela,
pergunta Gera Movimento Bancário, abas conforme F7G_CART, trava de duplicidade F7G_MOVBCO x
consolidado FINA100, validação do valor líquido/Natureza (ES_NATUCR), Valor Banco opcional,
Natureza e Tipo Processo fora da tela. Parâmetro ES_MOTBXCR deixa de ser utilizado.
@history 04/12/2026; Joni; Chamado 001041 - MIT031 GAP227 (ID047) - Baixa em Massa/Lote CAOA: motivo elegível
(F7G_XBXLOT = S) no F3, na digitação e antes de processar; referência bancária por baixa (Banco Emp
A6_XBCOEM, filial efetiva da SA6 e modalidade contábil gravados em E5_XBCOEM/E5_XBXFIL/E5_XBXCTB pelos PEs
SE5FI070/SE5FI080 antes do LP; DH consolidado com modalidade 2 na SE5/FK5); Reg.Compens. oculta nas 3 abas.
@history 08/12/2026; Joni; Chamado 001041 - Baixa de RA e NCC: a referência bancária passa a ser gravada também nela
(o padrão baixa RA/NCC por outro caminho, sem o SE5FI070; PE FA070ADTSE5 novo) e na FK5 que a baixa do RA gera.
@history 21/12/2026 - Joni - Chamado 001090: a SA6 e reposicionada na ordem 1 (filial+banco+agencia+conta) antes da FINA100 do
consolidado e das baixas com banco informado; o LP da baixa (Posicione na ordem do Banco Emp) deixava a SA6 em outra
ordem e o E5_BANCO recusava com REGNOIS (SA6, ordenacao 5).
@history 22/12/2026 - Joni - Chamado 001091: titulo com Razao Especial F (MEMO) baixado pelo lote gera a NCC com Razao
Especial A pelo PE FINM010, a mesma regra da FINA070. O PE so tratava baixa que movimenta banco. Erro na NCC desfaz o lote.
@version 4.1
/*/
//-----------------------------------------------------------------------------
User Function F0143201()
//--- Declaração de Variáveis ---
Local aArea    As Array
Local aBkpARot As Array

Private cMarca    As Character

Private cPastaErro 		:= "C:\TOTVS_LOG\"
Private cNomeErro  		:= "baixaCR_" + dToS(Date()) + "_" + StrTran(Time(), ":", "-") + ".txt"
Private cTextoErro      := ""

// Filtro Avançado
Private _aParInf 	:= {}
Private cProFilFil	:= ""
Private c1Avancado  := ""
Private c1CpAvanc   := ""
Private c2Avancado  := ""
Private c2CpAvanc   := ""
Private c3Avancado  := ""
Private c3CpAvanc   := ""
Private c4Avancado  := ""
Private c4CpAvanc   := ""
Private c5Avancado  := ""
Private c5CpAvanc   := ""
Private c6Avancado  := ""
Private c6CpAvanc   := ""
Private aRet     As Array

Private lMsErroAuto 	:= .F.
Private lAutoErrNoFile  := .T.
Private lMsHelpAuto 	:= .T.

//MIT031 - Edson Bella - 12/11/2026 - Controle do Motivo de Baixa do lote
Private cMotLote  := ""   // Motivo de baixa selecionado (MV_PAR05)
Private cCartMot  := ""   // F7G_CART   do motivo: A=Ambos / R=Receber / P=Pagar
Private cMovBcoM  := ""   // F7G_MOVBCO do motivo: S=Movimenta banco / N=Nao movimenta
Private cGeraMov  := ""   // Gera Movimento Bancario consolidado (MV_PAR06): S=Sim / N=Nao
Private lParLido  := .F.  // Indica que os parametros ja foram informados (reabertura da tela)
Private cTxtFwErro := ""

//Chamado 001041 (GAP227) - Referencia bancaria e modalidade contabil do lote, lidas pelos PEs SE5FI070/SE5FI080
Private _cF432Ctb := ""   // Modalidade: 1=baixa com consolidado; 3=baixa sem banco; branco=regra atual
Private _cF432Bco := ""   // Banco Emp (A6_XBCOEM) - somente modalidade 1
Private _cF432Fil := ""   // Filial efetiva da SA6 (A6_FILIAL) - somente modalidade 1
Private _cF432Lot := ""   // Numero do lote em processamento
Private _aF432Rec := {}   // RECNOs da SE5 gravados pelo PE na baixa em andamento
Private _cF432NCC := ""   // Chamado 001091 - erro na NCC da Razao Especial F (gravado pelo PE FINM010)
Private _cF432Inf := ""   // Chamado 001091 - NCC gerada na baixa, para o log do lote (gravado pelo PE FINM010)

//--- Inicialização de Variáveis ---
aArea    := FWGetArea()
aRet     := {}
aBkpARot := aRotina

If !ExistDir(cPastaErro)
	MakeDir(cPastaErro)
EndIf

If xGetParams(@aRet, ".T.")
	fMontaTela()
EndIf

aRotina := aBkpARot
FWRestArea(aArea)
Return
//-----------------------------------------------------------------------------
/*/{Protheus.doc} fMontaTela
Monta a tela principal com um browse de marcação (FWMarkBrowse) para que
o usuário selecione os títulos que serão processados.
@author Edson Bella - TOTVS
@since 03/12/2025
@type function
/*/
//-----------------------------------------------------------------------------
Static Function fMontaTela()
//--- Declaração de Variáveis ---
Local aArea      As Array
Local aCampos    As Array
Local oTempTable As Object
Local aColunas   As Array
Local cFontPad   As Character
Local oFontGrid  As Object
Local aFolders   As Array 

Private bSelPOP := {|| fPopula(.T.,".T.") }
Private bSelPOPT:= {|| fPopula(.T.,".F.") }
Private bSelNCC := {|| xSelRANCC(.F.) }
Private bSelNCCT:= {|| xSelRANCC(.T.) }
Private bSelCP  := {|| xSelCP(.F.) }
Private bSelCPT := {|| xSelCP(.T.) }

Private oDlgMark
Private oPanGrid
Private oMarkBrowse
Private oFolder
Private cAliasTmp := GetNextAlias()
Private cAliasRA  := GetNextAlias()
Private cAliasCP  := GetNextAlias()
Private cMarcaZ0  := "XX"

Private aTamanho := MsAdvSize()
Private nJanLarg := aTamanho[5]
Private nJanAltu := aTamanho[6]

Private nQtTotal:= 0
Private nVlTotal:= 0

Private nQtTtlRA:= 0
Private nVlTtlRA:= 0

Private nQtTtlCP:= 0
Private nVlTtlCP:= 0

Private nVlrFinal := 0
Private nVlrBanco := 0
Private nSldBanco := 0

Private    cFontUti   := "Tahoma"
Private    oFontSubN  := TFont():New(cFontUti,,-12,,.T.)

Private oPanelUp
Private oPanelMid
Private oPanelDown

// Objetos dos GETs do rodape (refresh individual)
Private oVarQtdT, oVlTotal, oVarQtdRA, oVlTtlRA, oVarQtdCP, oVlTtlCP
Private oVlrFinal, oVlrBco, oSldBco
Private oSayBco, oSaySld                  //MIT031 - rotulos ocultados quando nao ha Valor Banco
Private oTButton1, oTButton2, oTButton3, oTButton4

//--- Inicialização de Variáveis ---
aArea      := GetArea()
aCampos    := {}
oTempTable := Nil
aColunas   := {}
cFontPad   := 'Tahoma'
oFontGrid  := TFont():New(cFontPad,,-14)

aFolders := { 'Titulos CR', 'NCC/RA', 'Títulos CP' }  

oTempTable:= FWTemporaryTable():New(cAliasTmp)
oTempTable:SetFields( SetFields("CR") )
oTempTable:Create()

oTempRA:= FWTemporaryTable():New(cAliasRA)
oTempRA:SetFields( SetFields("RA") )
oTempRA:Create()

oTempCP:= FWTemporaryTable():New(cAliasCP)
oTempCP:SetFields( SetFields("CP") )
oTempCP:Create()

DEFINE MSDIALOG oDlgMark TITLE 'Baixa em Massa/Lote CAOA - Títulos para Baixa' FROM 000, 000  TO nJanAltu, nJanLarg COLORS 0, 16777215 PIXEL
oMarkBrowse := FWMarkBrowse():New()
oMarkBrowse:SetAlias(cAliasTmp)
oMarkBrowse:SetIgnoreARotina(.T.)
oMarkBrowse:SetMenuDef('MenuDef') 

oMarkRA := FWMarkBrowse():New()
oMarkRA:SetAlias(cAliasRA)
oMarkRA:SetIgnoreARotina(.T.)
oMarkRA:SetMenuDef('MenuDef')	 

oMarkCP := FWMarkBrowse():New()
oMarkCP:SetAlias(cAliasCP)
oMarkCP:SetIgnoreARotina(.T.)
oMarkCP:SetMenuDef('MenuDef')

aRotina  := {}

oFWLayer := FWLayer():New()
oFWLayer:Init( oDlgMark, .F., .T. )
oFWLayer:AddLine( 'UP', 10, .T. )
oFWLayer:AddLine( 'MID', 80, .T. )
oFWLayer:AddLine( 'DOWN', 15, .T. )

oPanelUp   := oFWLayer:GetlinePanel( 'UP' )
oPanelMid  := oFWLayer:GetlinePanel( 'MID' )
oPanelDown := oFWLayer:GetlinePanel( 'DOWN' )

oTButton1 := TButton():New( 005, 005, "Processa Baixas",oPanelUp,{|| u_F432AUX1()}, 60,10,,,.F.,.T.,.F.,,.F.,,,.F. )
oTButton2 := TButton():New( 005, 075, "Seleciona Títulos CR",oPanelUp,{|| Eval(bSelPOPT)}, 60,10,,,.F.,.T.,.F.,,.F.,,,.F. )
oTButton3 := TButton():New( 005, 145, "Seleciona NCC/RA",oPanelUp,{|| Eval(bSelNCCT)}, 60,10,,,.F.,.T.,.F.,,.F.,,,.F. )
oTButton4 := TButton():New( 005, 215, "Seleciona CP",oPanelUp,{|| Eval(bSelCPT)}, 60,10,,,.F.,.T.,.F.,,.F.,,,.F. )

oFolder := TFolder():New(0,0,aFolders,,oPanelMid,,,,.T.,,(nJanLarg/2)-1,(nJanAltu*0.80/2)-15)

@ 10,010 SAY 'Títulos a Receber: ' SIZE 60,030 FONT oFontSubN PIXEL OF oPanelDown
@ 10,070 MSGET oVarQtdT VAR nQtTotal Picture cPicQtd SIZE 25,08 when .f. OF oPanelDown COLOR CLR_BLACK  PIXEL
//@ 10,240 SAY 'Vlr Total Selecionado: ' SIZE 200,030 FONT oFontSubN PIXEL OF oPanelDown
@ 10,110 MSGET oVlTotal VAR nVlTotal Picture cPicVlr SIZE 65,08 when .f. OF oPanelDown COLOR CLR_BLACK  PIXEL


@ 10,210 SAY 'NCC/RA: ' SIZE 60,030 FONT oFontSubN PIXEL OF oPanelDown
@ 10,240 MSGET oVarQtdRA VAR nQtTtlRA Picture cPicQtd SIZE 25,08 when .f. OF oPanelDown COLOR CLR_BLACK  PIXEL
//@ 10,240 SAY 'Vlr Total Selecionado: ' SIZE 200,030 FONT oFontSubN PIXEL OF oPanelDown
@ 10,280 MSGET oVlTtlRA VAR nVlTtlRA Picture cPicVlr SIZE 65,08 when .f. OF oPanelDown COLOR CLR_BLACK  PIXEL

@ 10,380 SAY 'Títulos a Pagar: ' SIZE 60,030 FONT oFontSubN PIXEL OF oPanelDown
@ 10,440 MSGET oVarQtdCP VAR nQtTtlCP Picture cPicQtd SIZE 25,08 when .f. OF oPanelDown COLOR CLR_BLACK  PIXEL
//@ 10,240 SAY 'Vlr Total Selecionado: ' SIZE 200,030 FONT oFontSubN PIXEL OF oPanelDown
@ 10,480 MSGET oVlTtlCP VAR nVlTtlCP Picture cPicVlr SIZE 65,08 when .f. OF oPanelDown COLOR CLR_BLACK  PIXEL

@ 25,010 SAY 'Valor do Movimento: ' SIZE 60,030 FONT oFontSubN PIXEL OF oPanelDown
@ 25,110 MSGET oVlrFinal VAR nVlrFinal Picture cPicVlr SIZE 65,08 when .f. OF oPanelDown COLOR CLR_BLACK  PIXEL

@ 25,210 SAY oSayBco PROMPT 'Valor do Banco: ' SIZE 60,030 FONT oFontSubN PIXEL OF oPanelDown
@ 25,280 MSGET oVlrBco VAR nVlrBanco Picture cPicVlr SIZE 65,08 when .f. OF oPanelDown COLOR CLR_BLACK  PIXEL

@ 25,380 SAY oSaySld PROMPT 'Saldo: ' SIZE 60,030 FONT oFontSubN PIXEL OF oPanelDown
@ 25,480 MSGET oSldBco VAR nSldBanco Picture cPicVlr SIZE 65,08 when .f. OF oPanelDown COLOR CLR_BLACK  PIXEL

//MIT031 - Valor Banco considerado somente quando Gera Movimento Bancario = Sim
fAtuVlBco()

//MIT031 - Habilita abas/botoes conforme a carteira do motivo (F7G_CART)
fAplCart()

Processa({|| fPopula(.F.,".F.")}, 'Processando...')

IF fAbaOk("RA") .And. MSGYESNO("Deseja Seleciona NCCs?")
	Processa({|| xSelRANCC()}, 'Selecionando NCCs e RA...')
ENDIF

IF fAbaOk("CP") .And. MSGYESNO("Deseja Seleciona Títulos a Pagar?")
	Processa({|| xSelCP()}, 'Selecionando Contas a Pagar...')

ENDIF

fAtuTotais()

aColunas := fCriaCols("CR")
aColRA   := fCriaCols("RA")
aColCP   := fCriaCols("CP")

//oMarkBrowse:SetDescription('Títulos')
oMarkBrowse:DisableFilter()
oMarkBrowse:DisableConfig()
oMarkBrowse:DisableSeek()
oMarkBrowse:SetCustomMarkRec({||DBLCLICK(oMarkBrowse,"CR")})
oMarkBrowse:SetAllMark({|| fAllMark(oMarkBrowse,"CR")})
oMarkBrowse:DisableSaveConfig()
oMarkBrowse:SetFontBrowse(oFontGrid)
oMarkBrowse:SetFieldMark("OK")
//oMarkBrowse:SetMark(cMarca,cAliasTmp,"OK")
oMarkBrowse:SetTemporary(.T.)
oMarkBrowse:SetColumns(aColunas)

oMarkBrowse:SetValid({|| F106VLD()})

//oMarkBrowse:AllMark()
oMarkBrowse:SetOwner(oFolder:aDialogs[1])


//oMarkBrowse:SetDescription('Títulos')
oMarkRA:DisableFilter()
oMarkRA:DisableConfig()
oMarkRA:DisableSeek()
oMarkRA:SetCustomMarkRec({||DBLCLICK(oMarkRA,"RA")})
oMarkRA:SetAllMark({|| fAllMark(oMarkRA,"RA")})
oMarkRA:DisableSaveConfig()
oMarkRA:SetFontBrowse(oFontGrid)
oMarkRA:SetFieldMark("OK")
//oMarkRA:SetMark(cMarca,cAliasRA,"OK")
oMarkRA:SetTemporary(.T.)
oMarkRA:SetColumns(aColRA)

//oMarkBrowse:AllMark()
oMarkRA:SetOwner(oFolder:aDialogs[2])


//oMarkCP:SetDescription('Títulos')
oMarkCP:DisableFilter()
oMarkCP:DisableConfig()
oMarkCP:DisableSeek()
oMarkCP:SetCustomMarkRec({||DBLCLICK(oMarkCP,"CP")})
oMarkCP:SetAllMark({|| fAllMark(oMarkCP,"CP")})
oMarkCP:DisableSaveConfig()
oMarkCP:SetFontBrowse(oFontGrid)
oMarkCP:SetFieldMark("OK")
//oMarkCP:SetMark(cMarca,cAliasCP,"OK")
oMarkCP:SetTemporary(.T.)
oMarkCP:SetColumns(aColCP)
//oMarkBrowse:AllMark()
oMarkCP:SetOwner(oFolder:aDialogs[3])

oMarkBrowse:Activate()
oMarkRA:Activate()
oMarkCP:Activate()
ACTIVATE MsDialog oDlgMark CENTERED

oTempTable:Delete()
oTempCP:Delete()
oTempRA:Delete()
oMarkBrowse:DeActivate()
oMarkCP:DeActivate()
oMarkRA:DeActivate()

RestArea(aArea)
Return
//-----------------------------------------------------------------------------
/*/{Protheus.doc} MenuDef
Define o menu de botões (Ações Relacionadas) para o browse da baixa.
@author Edson Bella - TOTVS
@since 03/12/2025
@return aRotina, Array, Array com as definições de menu.
/*/
//-----------------------------------------------------------------------------
Static Function MenuDef()
Local aRotina As Array
aRotina := {}

//ADD OPTION aRotina TITLE 'Bx em Lote'  ACTION 'u_F432AUX1'     OPERATION 2 ACCESS 0
//ADD OPTION aRotina TITLE 'Sel RA/NCC'  ACTION 'Eval(bSelNCC)'     OPERATION 2 ACCESS 0
//ADD OPTION aRotina TITLE 'Sel CP'      ACTION 'Eval(bSelCP)'     OPERATION 2 ACCESS 0
Return aRotina

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fPopula
Executa a query SQL apropriada com base na seleção do usuário e popula a
tabela temporária usada no browse.
@author Edson Bella - TOTVS
@since 03/12/2025
@type function
/*/
//-----------------------------------------------------------------------------
Static Function fPopula(_lLimpa,_cEdit)
//--- Declaração de Variáveis ---
Local cQryDados As Character
Local nTotal    As Number
Local nAtual    As Number
Local _cTitCo   As Character
Local cFiltroFil As Character
Local cQryRel

//--- Inicialização de Variáveis ---
cQryDados := ''
nTotal    := 0
nAtual    := 0
_cTitCo   := ""
cFiltroFil:= StrTran(MV_PAR01, " ", "")
cFiltroFil:= "'" + StrTran(cFiltroFil, ",", "','") + "'"

If _lLimpa
	//MIT031 - Reabertura pelo botao "Seleciona Titulos CR": Motivo, Gera Mov. Bancario,
	//Banco/Agencia/Conta e Valor Banco ficam editaveis para permitir a troca do motivo.
	IF !xGetParams(@aRet, _cEdit, .T.)
		Return
	ENDIF
	(cAliasTmp)->(AvZap())
	nQtTotal := 0
	nVlTotal := 0

	//MIT031 - Revalida abas conforme a carteira do (novo) motivo e o Valor Banco
	fAtuVlBco()
	fAplCart()
End

//MIT031 - Motivo de carteira Pagar (F7G_CART = P): nao carrega titulos a Receber
If !fAbaOk("CR")
	(cAliasTmp)->(AvZap())
	nQtTotal := 0
	nVlTotal := 0
	RefreshAll()
	fAtuTotais(oMarkBrowse)
	Return
EndIf

_aParInf := { 2,MV_PAR15,MV_PAR16,MV_PAR17,MV_PAR18,MV_PAR19,MV_PAR20}
u_ZCREXECREL( XFILIAL("ZCR"), SuperGetMV("FS_C017651",.F.,"000010"), 0) // 0 = _aparinf preenchido
cQryRel := U_ExecFilAvanc( .f.)//------------ FILTRO AVANCADO ------------
If !Empty(MV_PAR02)
	cQryRel += " AND SE1.E1_XDIVIS = '"+MV_PAR02+"' "+ CRLF
Endif

//MIT031 - Tipo Processo fora da tela: assume sempre Baixa em Lote
If .T. //Baixa em Lote
	cQryDados += "SELECT DISTINCT"+ CRLF
	cQryDados += "  SE1.E1_FILORIG AS FILORIG, SE1.E1_FILIAL AS XEMP, SE1.E1_XDIVIS AS XDIVIS, SE1.E1_PREFIXO AS PREFIXO, SE1.E1_NUM AS NUMERO, SE1.E1_TIPO AS TIPO,  SE1.E1_CLIENTE AS CLIENTE, "+ CRLF
	cQryDados += "  SE1.E1_LOJA AS LOJA, SE1.E1_SALDO AS SALDO, SE1.E1_EMISSAO AS EMISSAO, SE1.E1_VALOR AS VALOR, SE1.R_E_C_N_O_ RECSE1, SE1.E1_PARCELA AS PARCELA, E1_NUM||E1_TIPO ||E1_LOJA AS DOCUMENTO,"+ CRLF
	cQryDados += "  SE1.E1_NOMCLI, SE1.E1_XNUMATR, SE1.E1_XREFER, SE1.E1_XTPSAP, SE1.E1_BAIXA, " + CRLF // CAMPOS NOVOS
	cQryDados += "  2 AS ORIGEM "+ CRLF
	cQryDados += "FROM "+RetSqlName("SE1")+" SE1 "+ CRLF
	cQryDados += "WHERE "+ CRLF
	cQryDados += " SE1.E1_TIPO NOT IN ('NCC','RA','PR') "+ CRLF
	cQryDados += " AND SE1.E1_SALDO > 0 "+ CRLF
	cQryDados += " AND SE1.D_E_L_E_T_ = ' ' "+ CRLF
	cQryDados += " AND SE1.E1_EMISSAO BETWEEN '"+dtos(MV_PAR03)+"' AND '"+dtos(MV_PAR04)+"' "+ CRLF
	cQryDados += cQryRel + CRLF

Endif

dbUseArea(.T.,"TOPCONN",TcGenQry(,,ChangeQuery(cQryDados)),'QRYDADTMP',.F.,.T.)

DbSelectArea('QRYDADTMP')
Count to nTotal
ProcRegua(nTotal)
QRYDADTMP->(DbGoTop())

While !QRYDADTMP->(EoF())
	nAtual++
	IncProc('Analisando registro ' + cValToChar(nAtual) + ' de ' + cValToChar(nTotal) + '...')

	If .F. //MIT031 - antigo Tipo Processo = 2 (nao utilizado; rotina sempre Baixa em Lote)
		If QRYDADTMP->ORIGEM == 1
			_cTitCo := aLLTRIM(QRYDADTMP->PREFIXO+QRYDADTMP->NUMERO+QRYDADTMP->PARCELA+QRYDADTMP->TIPO+QRYDADTMP->LOJA)
		Endif
		If QRYDADTMP->ORIGEM == 2 .and. (aLLTRIM(QRYDADTMP->DOCUMENTO) <> _cTitCo .OR. Empty(aLLTRIM(QRYDADTMP->DOCUMENTO)))
			QRYDADTMP->(DbSkip())
			Loop
		Endif
	Endif

	RecLock(cAliasTmp, .T.)
	(cAliasTmp)->OK          := If(QRYDADTMP->ORIGEM == 2, cMarcaZ0, "")
	(cAliasTmp)->E1_FILORIG  := QRYDADTMP->FILORIG
	(cAliasTmp)->E1_FILIAL   := QRYDADTMP->XEMP
	(cAliasTmp)->E1_XDIVIS   := QRYDADTMP->XDIVIS
	(cAliasTmp)->REGCON      := If(QRYDADTMP->ORIGEM == 2, _cTitCo, "")
	(cAliasTmp)->E1_PREFIXO  := QRYDADTMP->PREFIXO
	(cAliasTmp)->E1_NUM      := QRYDADTMP->NUMERO
	(cAliasTmp)->E1_TIPO     := QRYDADTMP->TIPO
	(cAliasTmp)->E1_PARCELA  := QRYDADTMP->PARCELA
	(cAliasTmp)->E1_CLIENTE  := QRYDADTMP->CLIENTE
	(cAliasTmp)->E1_LOJA     := QRYDADTMP->LOJA
	(cAliasTmp)->E1_XNOME    := QRYDADTMP->E1_NOMCLI
	(cAliasTmp)->E1_EMISSAO  := Stod(QRYDADTMP->EMISSAO)
	(cAliasTmp)->E1_VALOR    := QRYDADTMP->VALOR
	(cAliasTmp)->E1_SALDO    := QRYDADTMP->SALDO
	(cAliasTmp)->RECSE1      := QRYDADTMP->RECSE1
	(cAliasTmp)->E1_BAIXA    := Stod(QRYDADTMP->E1_BAIXA)
	(cAliasTmp)->E1_XNUMATR  := QRYDADTMP->E1_XNUMATR
	(cAliasTmp)->E1_XREFER   := QRYDADTMP->E1_XREFER
	(cAliasTmp)->E1_XTPSAP   := QRYDADTMP->E1_XTPSAP
	(cAliasTmp)->(MsUnlock())

	QRYDADTMP->(DbSkip())
EndDo

(cAliasTmp)->(dbGoTop())

RefreshAll()

QRYDADTMP->(DbCloseArea())
(cAliasTmp)->(DbGoTop())

If _lLimpa
	aColunas   := fCriaCols("CR")
	RefreshAll()
	fAtuTotais(oMarkBrowse)
End

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fCriaCols
Define e cria a estrutura de colunas para o browse de marcação (FWMarkBrowse).
@author Edson Bella - TOTVS
@since 04/12/2025
/*/
//-----------------------------------------------------------------------------
Static Function fCriaCols(cOpt)
Local nAtual   As Number
Local aColunas As Array
Local aEstrut  As Array
Local oColumn  As Object
nAtual   := 0
aColunas := {}
aEstrut  := {}

IF cOpt == 'CR'
	aAdd(aEstrut, { 'E1_FILORIG', 'Filial'      , 'C', GetSx3Cache("E1_FILORIG","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_FILIAL' , 'Empresa'     , 'C', GetSx3Cache("E1_FILIAL"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XDIVIS' , 'Divisao'     , 'C', GetSx3Cache("E1_XDIVIS" ,"X3_TAMANHO"), 0, ''})
	//Chamado 001041 (GAP227) - Reg.Compens. oculta no browse (o campo REGCON continua na temporaria)
	//aAdd(aEstrut, { 'REGCON'    , 'Reg.Compens.', 'C', 20, 0, ''})
	aAdd(aEstrut, { 'E1_PREFIXO', 'Prefixo'     , 'C', GetSx3Cache("E1_PREFIXO","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_NUM'    , 'Numero'      , 'C', GetSx3Cache("E1_NUM"    ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_TIPO'   , 'Tipo'        , 'C', GetSx3Cache("E1_TIPO"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_PARCELA', 'Parcela'     , 'C', GetSx3Cache("E1_PARCELA","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_CLIENTE', 'Cod. Cliente', 'C', GetSx3Cache("E1_CLIENTE","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_LOJA'   , 'Loja'        , 'C', GetSx3Cache("E1_LOJA"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XNOME'  , 'Nome Cliente', 'C', 25, 0, ''}) //Chamado 001041: largura reduzida para os valores caberem sem rolagem
	aAdd(aEstrut, { 'E1_EMISSAO', 'Emissao'     , 'D', GetSx3Cache("E1_EMISSAO","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_VALOR'  , 'Valor Titulo'       , 'N', GetSx3Cache("E1_VALOR"  ,"X3_TAMANHO"), 2, cPicVlr})
	aAdd(aEstrut, { 'E1_SALDO'  , 'Saldo', 'N', GetSx3Cache("E1_SALDO"  ,"X3_TAMANHO"), 2, cPicVlr})
	aAdd(aEstrut, { 'E1_BAIXA'  , 'Dt. Baixa'   , 'D', GetSx3Cache("E1_BAIXA"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XNUMATR', 'Num. Apolice', 'C', GetSx3Cache("E1_XNUMATR" ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XREFER' , 'Referencia'  , 'C', GetSx3Cache("E1_XREFER"  ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XTPSAP' , 'Tp. SAP'     , 'C', GetSx3Cache("E1_XTPSAP"  ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'RECSE1'    , 'RECSE1'      , 'N', 15, 0, ''})

	For nAtual := 1 To Len(aEstrut)
		oColumn := FWBrwColumn():New()
		oColumn:SetData(&('{|| ' + cAliasTmp + '->' + aEstrut[nAtual][1] +'}'))
		oColumn:SetTitle(aEstrut[nAtual][2])
		oColumn:SetType(aEstrut[nAtual][3])
		oColumn:SetSize(aEstrut[nAtual][4])
		oColumn:SetDecimal(aEstrut[nAtual][5])
		oColumn:SetPicture(aEstrut[nAtual][6])
		aAdd(aColunas, oColumn)
	Next
ELSEIF cOpt == 'RA'
	aAdd(aEstrut, { 'E1_FILORIG', 'Filial'      , 'C', GetSx3Cache("E1_FILORIG","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_FILIAL' , 'Empresa'     , 'C', GetSx3Cache("E1_FILIAL"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XDIVIS' , 'Divisao'     , 'C', GetSx3Cache("E1_XDIVIS" ,"X3_TAMANHO"), 0, ''})
	//Chamado 001041 (GAP227) - Reg.Compens. oculta no browse (o campo REGCON continua na temporaria)
	//aAdd(aEstrut, { 'REGCON'    , 'Reg.Compens.', 'C', 20, 0, ''})
	aAdd(aEstrut, { 'E1_PREFIXO', 'Prefixo'     , 'C', GetSx3Cache("E1_PREFIXO","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_NUM'    , 'Numero'      , 'C', GetSx3Cache("E1_NUM"    ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_TIPO'   , 'Tipo'        , 'C', GetSx3Cache("E1_TIPO"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_PARCELA', 'Parcela'     , 'C', GetSx3Cache("E1_PARCELA","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_CLIENTE', 'Cod. Cliente', 'C', GetSx3Cache("E1_CLIENTE","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_LOJA'   , 'Loja'        , 'C', GetSx3Cache("E1_LOJA"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XNOME'  , 'Nome Cliente', 'C', 25, 0, ''}) //Chamado 001041: largura reduzida para os valores caberem sem rolagem
	aAdd(aEstrut, { 'E1_EMISSAO', 'Emissao'     , 'D', GetSx3Cache("E1_EMISSAO","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_VALOR'  , 'Valor Titulo'       , 'N', GetSx3Cache("E1_VALOR"  ,"X3_TAMANHO"), 2, cPicVlr})
	//aAdd(aEstrut, { 'E1_SALDO'  , 'Valor do Credito', 'N', GetSx3Cache("E1_SALDO"  ,"X3_TAMANHO"), 2, cPicVlr})
	aAdd(aEstrut, { 'E1_SALDO2' , 'Valor Utilizado' , 'N', GetSx3Cache("E1_SALDO"  ,"X3_TAMANHO"), 2, cPicVlr})
	aAdd(aEstrut, { 'E1_SALDO3' , 'Saldo'           , 'N', GetSx3Cache("E1_SALDO"  ,"X3_TAMANHO"), 2, cPicVlr})
	aAdd(aEstrut, { 'E1_BAIXA'  , 'Dt. Baixa'   , 'D', GetSx3Cache("E1_BAIXA"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XNUMATR', 'Num. Apolice', 'C', GetSx3Cache("E1_XNUMATR" ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XREFER' , 'Referencia'  , 'C', GetSx3Cache("E1_XREFER"  ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XTPSAP' , 'Tp. SAP'     , 'C', GetSx3Cache("E1_XTPSAP"  ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'RECSE1'    , 'RECSE1'      , 'N', 15, 0, ''})

	For nAtual := 1 To Len(aEstrut)
		oColumn := FWBrwColumn():New()
		oColumn:SetData(&('{|| ' + cAliasRA + '->' + aEstrut[nAtual][1] +'}'))
		oColumn:SetTitle(aEstrut[nAtual][2])
		oColumn:SetType(aEstrut[nAtual][3])
		oColumn:SetSize(aEstrut[nAtual][4])
		oColumn:SetDecimal(aEstrut[nAtual][5])
		oColumn:SetPicture(aEstrut[nAtual][6])
		aAdd(aColunas, oColumn)
	Next

ELSEIF cOpt == 'CP'
	aAdd(aEstrut, { 'E2_FILORIG', 'Filial'      , 'C', GetSx3Cache("E2_FILORIG","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E2_FILIAL' , 'Empresa'     , 'C', GetSx3Cache("E2_FILIAL"   ,"X3_TAMANHO"), 0, ''})
	//Chamado 001041 (GAP227) - Reg.Compens. oculta no browse (o campo REGCON continua na temporaria)
	//aAdd(aEstrut, { 'REGCON'    , 'Reg.Compens.', 'C', 20, 0, ''})
	aAdd(aEstrut, { 'E2_PREFIXO', 'Prefixo'     , 'C', GetSx3Cache("E2_PREFIXO","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E2_NUM'    , 'Numero'      , 'C', GetSx3Cache("E2_NUM"    ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E2_TIPO'   , 'Tipo'        , 'C', GetSx3Cache("E2_TIPO"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E2_PARCELA', 'Parcela'     , 'C', GetSx3Cache("E2_PARCELA","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E2_FORNECE', 'Cod. Fornecedor', 'C', GetSx3Cache("E2_FORNECE","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E2_LOJA'   , 'Loja'        , 'C', GetSx3Cache("E2_LOJA"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E2_NOMFOR'  , 'Nome Fornecedor', 'C', 25, 0, ''}) //Chamado 001041: largura reduzida para os valores caberem sem rolagem
	aAdd(aEstrut, { 'E2_EMISSAO', 'Emissao'     , 'D', GetSx3Cache("E2_EMISSAO","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E2_VALOR'  , 'Valor Titulo'       , 'N', GetSx3Cache("E2_VALOR"  ,"X3_TAMANHO"), 2, cPicVlr})
	//aAdd(aEstrut, { 'E2_SALDO'  , 'Valor do Credito', 'N', GetSx3Cache("E2_SALDO"  ,"X3_TAMANHO"), 2, cPicVlr})
	aAdd(aEstrut, { 'E2_SALDO2' , 'Valor Utilizado' , 'N', GetSx3Cache("E2_SALDO"  ,"X3_TAMANHO"), 2, cPicVlr})
	aAdd(aEstrut, { 'E2_SALDO3' , 'Saldo'           , 'N', GetSx3Cache("E2_SALDO"  ,"X3_TAMANHO"), 2, cPicVlr})
	aAdd(aEstrut, { 'E2_BAIXA'  , 'Dt. Baixa'   , 'D', GetSx3Cache("E2_BAIXA"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E2_XNUMATR', 'Num. Apolice', 'C', GetSx3Cache("E2_XNUMATR" ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E2_XREFERE' , 'Referencia'  , 'C', GetSx3Cache("E2_XREFERE"  ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E2_XTPSAP' , 'Tp. SAP'     , 'C', GetSx3Cache("E2_XTPSAP"  ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'RECSE2'    , 'RECSE2'      , 'N', 15, 0, ''})

	For nAtual := 1 To Len(aEstrut)
		oColumn := FWBrwColumn():New()
		oColumn:SetData(&('{|| ' + cAliasCP + '->' + aEstrut[nAtual][1] +'}'))
		oColumn:SetTitle(aEstrut[nAtual][2])
		oColumn:SetType(aEstrut[nAtual][3])
		oColumn:SetSize(aEstrut[nAtual][4])
		oColumn:SetDecimal(aEstrut[nAtual][5])
		oColumn:SetPicture(aEstrut[nAtual][6])
		aAdd(aColunas, oColumn)
	Next
ENDIF

Return aColunas

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F432AUX1
Ponto de entrada para o botão 'BX Massa/Lote' do menu, que dispara o processamento
dos títulos marcados no browse.
@author Edson Bella - TOTVS
@since 04/12/2025
/*/
//-----------------------------------------------------------------------------
User Function F432AUX1()
Local cLoteProc := ""

//MIT031 - Revalida todas as regras ANTES de gravar qualquer baixa ou movimento bancario
If !fVldLote()
	Return
EndIf

lMsErroAuto := .F.
cTxtFwErro  := ""

begin transaction
	Processa({|| cLoteProc := fProcessa()}, 'Processando...')

	//MIT031 - Falha em qualquer baixa ou na geracao do consolidado (FINA100):
	//desfaz todo o lote, nenhum titulo fica baixado sem o movimento solicitado.
	If lMsErroAuto
		DisarmTransaction()
	EndIf
end transaction

//MIT031 - Log e mensagens fora da transacao (nao mantem locks durante interacao com o usuario)
If lMsErroAuto
	cTextoErro += "*** ROLLBACK EFETUADO: nenhuma baixa ou movimento bancario do lote " + cLoteProc + " foi mantido. ***" + CRLF
EndIf

MemoWrite(cPastaErro + cNomeErro, cTextoErro)
ShellExecute("OPEN", cNomeErro, "", cPastaErro, 1)

If lMsErroAuto
	FWAlertError(cTxtFwErro+CRLF+CRLF+"Feito rollback`s de todas as transações realizadas.", "Erro no processamento")
Else
	MsgInfo("Baixa em Massa/Lote CAOA concluída. Número do Lote: "+cLoteProc, "Baixa em Massa/Lote CAOA")
EndIf

oDlgMark:End()

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fProcessa
Percorre os registros marcados na tabela temporária e executa a operação
da baixa, gerando um log ao final.
@author Edson Bella - TOTVS
@since 04/12/2025
/*/
//-----------------------------------------------------------------------------
Static Function fProcessa()
//--- Declaração de Variáveis ---
Local aArea     As Array
Local nAtual    As Number
Local nTotal    As Number
Local nTotMarc  As Number
Local aBaixa    As Array
Local aTitulo   As Array
Local _nRecSE5  As Number
Local _nTipo    As Number
Local nAux      As Number
Local aTitBx    As Array
Local aLogErro  As Array
Local _cFilOri  As Character
Local aKeysP46  As Array
Local nBaixas   As Number
Local aFINA100  As Array
Local nSaldoE1  As Number
//Local nPos      As Number
Local cHistor   As Character
Local cNaturez  As Character
Local cMotBx    As Character
Local dDtBaixa  As Date
Local dDtCredit As Date

//MIT031 - Nova ordem dos parametros:
//05=Motivo 06=Gera Mov.Banc. 07=Banco 08=Agencia 09=Conta 10=Lote 11=Historico
//12=Data Baixa 13=Data Credito 14=Valor Banco 15..20=Filtros Avancados
//As variaveis mantem os nomes antigos (cMV_PAR05..12) para nao alterar o restante da rotina.
Local cMV_PAR05	:= MV_PAR07 // Banco
Local cMV_PAR06	:= MV_PAR08 // Agencia
Local cMV_PAR07	:= MV_PAR09 // Conta
Local cMV_PAR08	:= MV_PAR10 // Lote

Local cMV_PAR10	:= MV_PAR11 // Historico
Local cMV_PAR11	:= MV_PAR12 // Data da Baixa
Local cMV_PAR12	:= MV_PAR13 // Data Credito
Local lGeraMov  := (cGeraMov == "S")   // Gera movimento consolidado pela FINA100
Local lBxMovBco := (cMovBcoM == "S")   // Baixas individuais movimentam banco (F7G_MOVBCO)

lMsErroAuto := .F.

If Empty(cMV_PAR08)
	cMV_PAR08 := Soma1(SuperGetMV("FS_C71601"))
	PutMV("FS_C71601", cMV_PAR08)
EndIf

//Chamado 001041 (GAP227) - modalidade contabil do lote, gravada na SE5/FK5 pelos PEs SE5FI070/SE5FI080
//1 = baixa com consolidado (LP da baixa pelo Banco Emp) / 3 = baixa sem banco / branco = regra atual
_cF432Lot := cMV_PAR08
_cF432Ctb := fModCtb()
If _cF432Ctb <> "1"
	_cF432Bco := ""
	_cF432Fil := ""
EndIf

//MIT031 - As validacoes de valor liquido / saldo / natureza foram para fVldLote(),
//executada antes do inicio da transacao (F432AUX1).

//--- Variáveis utilizados para controle da geração do movimento bancário ---
nBaixas   := 0
aFINA100  := {}
nSaldoE1  := 0
cHistor   := ""
cNaturez  := IIf(lGeraMov, SuperGetMV("ES_NATUCR",.F.,""), "") //Natureza do movimento consolidado (somente se Gera Mov. = Sim)
cMotBx    := cMotLote //MIT031 - Motivo informado na tela (ES_MOTBXCR deixa de ser utilizado)

//--- Inicialização de Variáveis ---
aArea    := FWGetArea()
cMarca   := oMarkBrowse:Mark()
cMarcaRA := oMarkRA:Mark()
cMarcaCP := oMarkCP:Mark()
nAtual   := 0
nTotal   := 0
nTotMarc := 0
aBaixa   := {}
aTitulo  := {}
_nRecSE5 := 0
_nTipo   := 1 //MIT031 - Tipo Processo fora da tela: sempre Baixa em Lote
nAux     := 0
_cFilOri := cFilAnt
aTitBx   := {}
aLogErro := {}

DbSelectArea(cAliasTmp)
(cAliasTmp)->(DbGoTop())
Count To nTotal
ProcRegua(nTotal)

cHistor  := "BX LOTE: "+cMV_PAR08 
dDtBaixa := cMV_PAR11 // Data da Baixa
dDtCredit:= cMV_PAR12 // Data Crédito

(cAliasTmp)->(DbGoTop())
While ! (cAliasTmp)->(EoF()) .and. !lMsErroAuto
	nAtual++
	IncProc('Baixando Títulos a Receber ' + cValToChar(nAtual) + ' de ' + cValToChar(nTotal) + '...')

	aTitBx      := {}
	lMsErroAuto := .F.

	If oMarkBrowse:IsMark(cMarca)
		nTotMarc++

		DbSelectArea("SE1")
		SE1->(DbSetOrder(1))
		SE1->(DbGoTo((cAliasTmp)->RECSE1))
		
		//Seta a filial de Acordo com a Filial do Título
		If SE1->E1_FILORIG != _cFilOri
			cFilAnt := SE1->E1_FILORIG
			cNumEmp := cEmpAnt + cFilAnt
			OpenFile(cNumEmp)
		Endif

		If _nTipo == 1 //Baixa em massa/lote

			nSaldoE1 := (cAliasTmp)->E1_SALDO

			//MIT031 - Edson Bella - 13/11/2026 - Titulo em cobranca bancaria (E1_SITUACA <> 0) com motivo que
			//nao movimenta banco (F7G_MOVBCO = N): o FINA070 recusa a baixa (FA070MOTIN). Transfere o titulo
			//para carteira (FINA060) antes da baixa. Em caso de erro, o lote inteiro e desfeito (rollback).
			If !lBxMovBco .And. !Empty(SE1->E1_SITUACA) .And. SE1->E1_SITUACA <> "0"
				fTrfCart(dDtBaixa)
				SE1->(DbGoTo((cAliasTmp)->RECSE1))
			EndIf

			aBaixa :=	{	{"E1_PREFIXO"	,SE1->E1_PREFIXO	,Nil    },;
							{"E1_NUM"		,SE1->E1_NUM		,Nil    },;
							{"E1_PARCELA"	,SE1->E1_PARCELA	,Nil    },;
							{"E1_TIPO"		,SE1->E1_TIPO		,Nil    },;
							{"AUTMOTBX"		,cMotBx             ,Nil    },;
							{"AUTDTBAIXA"	,dDtBaixa           ,Nil    },;
							{"AUTDTCREDITO"	,dDtCredit          ,Nil    },;
							{"AUTHIST"		,cHistor            ,Nil    },;
							{"AUTJUROS"		,0                  ,Nil,.T.},;
							{"AUTVALREC"	,nSaldoE1           ,Nil    };
						}

			aKeysP46 := { SE1->E1_FILIAL, SE1->E1_FILIAL, SE1->E1_XDIVIS, SE1->E1_FILORIG, SE1->E1_BAIXA, SE1->E1_XREFER, SE1->E1_PARCELA }

			//MIT031 - Motivo com F7G_MOVBCO = S: a baixa individual movimenta o banco informado na tela
			If lBxMovBco
				aAdd(aBaixa, {"AUTBANCO"   ,cMV_PAR05 ,Nil})
				aAdd(aBaixa, {"AUTAGENCIA" ,cMV_PAR06 ,Nil})
				aAdd(aBaixa, {"AUTCONTA"   ,cMV_PAR07 ,Nil})
				fPosSA6(cMV_PAR05, cMV_PAR06, cMV_PAR07) //Chamado 001090 - SA6 na ordem 1 antes da baixa
			EndIf

			_aF432Rec := {} //Chamado 001041 - RECNOs da SE5 desta baixa (PE SE5FI070)
			_cF432NCC := ""
			_cF432Inf := ""
			If !lMsErroAuto //MIT031 - nao baixa se a transferencia para carteira falhou
				MSExecAuto({|x,y| Fina070(x,y)},aBaixa,3)
			EndIf
			If !Empty(_cF432NCC) //Chamado 001091 - a NCC da Razao Especial F nao foi gerada: desfaz o lote
				lMsErroAuto := .T.
				cTextoErro  += _cF432NCC + CRLF
			EndIf

			If lMsErroAuto
				cTextoErro += "Houve erros na Baixa do titulo, segue inconsistencia a baixo para analise:" + CRLF
				cTxtFwErro := "Houve erros na Baixa do titulo, segue inconsistencia a baixo para analise:" + CRLF
				aLogErro := GetAutoGRLog()
				For nAux := 1 To Len(aLogErro)
					cTextoErro += aLogErro[nAux] + CRLF
					cTxtFwErro += aLogErro[nAux] + CRLF
				Next
				cTxtFwErro += _cF432NCC //Chamado 001091
			Else
				cTextoErro += "Baixa de Título com sucesso: "+SE1->E1_FILIAL+SE1->E1_CLIENTE+SE1->E1_LOJA+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO + CRLF + _cF432Inf

				dbSelectArea("SE1")
				RecLock("SE1")
				SE1->E1_LOTE:=cMV_PAR08
				MsUnLock()

			/*	dbSelectArea("SE5")
				dbSetOrder(3)
				dbSeek(SE1->E1_FILIAL+cMV_PAR05+cMV_PAR06+cMV_PAR07+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO+Dtos(dDatabase))
				RecLock("SE5")
				SE5->E5_LOTE:=cMV_PAR08
				MsUnLock()
			*/	

				nBaixas += nSaldoE1
			Endif
		Endif

		//Volta a Empresa Original e o número da Empresa
		If _cFilOri <> cFilAnt
			cFilAnt := _cFilOri
			cNumEmp := cEmpAnt + cFilAnt
			OpenFile(cNumEmp)
		Endif
	Endif
	(cAliasTmp)->(DbSkip())
EndDo


(cAliasRA)->(DbGoTop())
While ! (cAliasRA)->(EoF()) .and. !lMsErroAuto
	nAtual++
	IncProc('Baixandos RAs e NCCs ' + cValToChar(nAtual) + ' de ' + cValToChar(nTotal) + '...')

	aTitBx      := {}
	lMsErroAuto := .F.

	If oMarkRA:IsMark(cMarcaRA)
		nTotMarc++

		DbSelectArea("SE1")
		SE1->(DbSetOrder(1))
		SE1->(DbGoTo((cAliasRA)->RECSE1))
		
		//Seta a filial de Acordo com a Filial do Título
		If SE1->E1_FILORIG != _cFilOri
			cFilAnt := SE1->E1_FILORIG
			cNumEmp := cEmpAnt + cFilAnt
			OpenFile(cNumEmp)
		Endif

		If _nTipo == 1 //Baixa em massa/lote

			nSaldoE1 := (cAliasRA)->E1_SALDO2

			aBaixa :=	{	{"E1_PREFIXO"	,SE1->E1_PREFIXO	,Nil    },;
							{"E1_NUM"		,SE1->E1_NUM		,Nil    },;
							{"E1_PARCELA"	,SE1->E1_PARCELA	,Nil    },;
							{"E1_TIPO"		,SE1->E1_TIPO		,Nil    },;
							{"AUTMOTBX"		,cMotBx             ,Nil    },;
							{"AUTDTBAIXA"	,dDtBaixa           ,Nil    },;
							{"AUTDTCREDITO"	,dDtCredit          ,Nil    },;
							{"AUTHIST"		,cHistor            ,Nil    },;
							{"AUTJUROS"		,0                  ,Nil,.T.},;
							{"AUTVALREC"	,nSaldoE1           ,Nil    };
						}

			aKeysP46 := { SE1->E1_FILIAL, SE1->E1_FILIAL, SE1->E1_XDIVIS, SE1->E1_FILORIG, SE1->E1_BAIXA, SE1->E1_XREFER, SE1->E1_PARCELA }

			//MIT031 - Motivo com F7G_MOVBCO = S: a baixa individual movimenta o banco informado na tela
			If lBxMovBco
				aAdd(aBaixa, {"AUTBANCO"   ,cMV_PAR05 ,Nil})
				aAdd(aBaixa, {"AUTAGENCIA" ,cMV_PAR06 ,Nil})
				aAdd(aBaixa, {"AUTCONTA"   ,cMV_PAR07 ,Nil})
				fPosSA6(cMV_PAR05, cMV_PAR06, cMV_PAR07) //Chamado 001090 - SA6 na ordem 1 antes da baixa
			EndIf

			_aF432Rec := {} //Chamado 001041 - RECNOs da SE5 desta baixa (PE SE5FI070)
			MSExecAuto({|x,y| Fina070(x,y)},aBaixa,3)

			If lMsErroAuto
				cTextoErro += "Houve erros na Baixa do titulo, segue inconsistencia a baixo para analise:" + CRLF
				cTxtFwErro := "Houve erros na Baixa do titulo, segue inconsistencia a baixo para analise:" + CRLF
				aLogErro := GetAutoGRLog()
				For nAux := 1 To Len(aLogErro)
					cTextoErro += aLogErro[nAux] + CRLF
					cTxtFwErro += aLogErro[nAux] + CRLF
				Next
			Else
				cTextoErro += "Baixa de Título com sucesso: "+SE1->E1_FILIAL+SE1->E1_CLIENTE+SE1->E1_LOJA+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO + CRLF

				dbSelectArea("SE1")
				RecLock("SE1")
				SE1->E1_LOTE:=cMV_PAR08
				MsUnLock()

				//Chamado 001041 - grava o lote nos registros da SE5 desta baixa (RECNOs guardados pelo PE SE5FI070).
				//Sem o PE no RPO, mantem a regra anterior (registro da SE5 posicionado apos a baixa).
				fLoteSE5(cMV_PAR08)
				

				nBaixas -= nSaldoE1
			Endif
		Endif

		//Volta a Empresa Original e o número da Empresa
		If _cFilOri <> cFilAnt
			cFilAnt := _cFilOri
			cNumEmp := cEmpAnt + cFilAnt
			OpenFile(cNumEmp)
		Endif
	Endif
	(cAliasRA)->(DbSkip())
EndDo

(cAliasCP)->(DbGoTop())
While !(cAliasCP)->(EoF()) .and. !lMsErroAuto
	nAtual++
	IncProc('Baixandos Titulos a Pagar ' + cValToChar(nAtual) + ' de ' + cValToChar(nTotal) + '...')

	aTitBx      := {}
	lMsErroAuto := .F.

	If oMarkCP:IsMark(cMarcaCP)
		nTotMarc++

		DbSelectArea("SE2")
		SE2->(DbSetOrder(1))
		SE2->(DbGoTo((cAliasCP)->RECSE2))
		
		//Seta a filial de Acordo com a Filial do Título
		If SE2->E2_FILORIG != _cFilOri
			cFilAnt := SE2->E2_FILORIG
			cNumEmp := cEmpAnt + cFilAnt
			OpenFile(cNumEmp)
		Endif

		If _nTipo == 1 //Baixa em massa/lote

			nSaldoE2 := (cAliasCP)->E2_SALDO2

			aBaixa :=	{	{"E2_PREFIXO"	,SE2->E2_PREFIXO	,Nil    },;
							{"E2_NUM"		,SE2->E2_NUM		,Nil    },;
							{"E2_PARCELA"	,SE2->E2_PARCELA	,Nil    },;
							{"E2_TIPO"		,SE2->E2_TIPO		,Nil    },;
							{"E2_FORNECE"	,SE2->E2_FORNECE	,Nil    },;
							{"E2_LOJA"		,SE2->E2_LOJA		,Nil    },;
							{"AUTMOTBX"		,cMotBx             ,Nil    },;
							{"AUTDTBAIXA"	,dDtBaixa           ,Nil    },;
							{"AUTDTCREDITO"	,dDtCredit          ,Nil    },;
							{"AUTHIST"		,cHistor            ,Nil    },;
							{"AUTJUROS"		,0                  ,Nil,.T.},;
							{"AUTVLRPG"		,nSaldoE2           ,Nil    };
						}

			//aKeysP46 := { SE2->E2_FILIAL, SE2->E2_FILIAL, SE2->E2_XDIVIS, SE2->E2_FILORIG, SE2->E2_BAIXA, SE2->E2_XREFER, SE2->E2_PARCELA }

			//MIT031 - Motivo com F7G_MOVBCO = S: a baixa individual movimenta o banco informado na tela
			If lBxMovBco
				aAdd(aBaixa, {"AUTBANCO"   ,cMV_PAR05 ,Nil})
				aAdd(aBaixa, {"AUTAGENCIA" ,cMV_PAR06 ,Nil})
				aAdd(aBaixa, {"AUTCONTA"   ,cMV_PAR07 ,Nil})
				fPosSA6(cMV_PAR05, cMV_PAR06, cMV_PAR07) //Chamado 001090 - SA6 na ordem 1 antes da baixa
			EndIf

			MSExecAuto({|x,y| Fina080(x,y)},aBaixa,3)

			If lMsErroAuto
				cTextoErro += "Houve erros na Baixa do titulo, segue inconsistencia a baixo para analise:" + CRLF
				cTxtFwErro := "Houve erros na Baixa do titulo, segue inconsistencia a baixo para analise:" + CRLF
				aLogErro := GetAutoGRLog()
				For nAux := 1 To Len(aLogErro)
					cTextoErro += aLogErro[nAux] + CRLF
					cTxtFwErro += aLogErro[nAux] + CRLF
				Next
			Else
				cTextoErro += "Baixa de Título com sucesso: "+SE2->E2_FILIAL+SE2->E2_FORNECE+SE2->E2_LOJA+SE2->E2_PREFIXO+SE2->E2_NUM+SE2->E2_PARCELA+SE2->E2_TIPO + CRLF

				dbSelectArea("SE2")
				RecLock("SE2")
				SE2->E2_LOTE:=cMV_PAR08
				MsUnLock()

			/*	dbSelectArea("SE5")
				dbSetOrder(3)
				dbSeek(SE1->E1_FILIAL+cMV_PAR05+cMV_PAR06+cMV_PAR07+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO+Dtos(dDatabase))
				RecLock("SE5")
				SE5->E5_LOTE:=cMV_PAR08
				MsUnLock()
			*/	

				nBaixas -= nSaldoE2
			Endif
		Endif

		//Volta a Empresa Original e o número da Empresa
		If _cFilOri <> cFilAnt
			cFilAnt := _cFilOri
			cNumEmp := cEmpAnt + cFilAnt
			OpenFile(cNumEmp)
		Endif
	Endif
	(cAliasCP)->(DbSkip())
EndDo

//MIT031 - Consolidado so e gerado com Gera Movimento Bancario = Sim. A combinacao
//F7G_MOVBCO = S x Gera Mov. = Sim ja foi bloqueada em fVldLote (evita duplicidade).
//Protecao adicional: se o liquido efetivamente baixado nao for positivo, desfaz o lote.
IF lGeraMov .and. !lMsErroAuto .and. nBaixas <= 0
	lMsErroAuto := .T.
	cTxtFwErro  := "O valor líquido do lote deve ser maior que zero para gerar o movimento bancário consolidado." + CRLF
	cTextoErro  += cTxtFwErro
ENDIF

IF lGeraMov .and. nBaixas > 0 .and. !lMsErroAuto
	cHistor := IIF(!EMPTY(cMV_PAR10),cMV_PAR10,"BX AUTOMATICA LT: "+cMV_PAR08)
	//Chamado 000821
	aFINA100 := {   {"E5_DATA"        ,dDtCredit               ,Nil},;
					{"E5_DTDISPO"     ,dDtCredit               ,Nil},;
					{"E5_MOEDA"       ,"M1"                    ,Nil},;
					{"E5_VALOR"       ,nBaixas                 ,Nil},;
					{"E5_NATUREZ"     ,cNaturez                ,Nil},;
					{"E5_BANCO"       ,cMV_PAR05               ,Nil},;
					{"E5_AGENCIA"     ,cMV_PAR06               ,Nil},;
					{"E5_CONTA"       ,cMV_PAR07               ,Nil},;
					{"E5_VENCTO"      ,dDataBase               ,Nil},;
					{"E5_BENEF"       ,""                      ,Nil},;
					{"E5_HISTOR"      ,cHistor                 ,Nil},;
					{"E5_LOTE"        ,cMV_PAR08               ,Nil},;
					{"NCTBONLINE"     ,2                       ,Nil}} //1=Sim;2=Não

	lMsErroAuto := .F.

	//Chamado 001090 - o LP da baixa (CT5, Posicione na ordem do Banco Emp A6_XBCOEM) pode deixar a SA6 em outra ordem;
	//o E5_BANCO valida com ExistCpo("SA6") pela ordem corrente e recusava com REGNOIS (SA6, ordenacao 5).
	fPosSA6(cMV_PAR05, cMV_PAR06, cMV_PAR07)

	MSExecAuto({|x,y,z| FinA100(x,y,z)},0,aFINA100,4)
		
	If lMsErroAuto
		cTextoErro += "Houve erro na inclusão da movimentação a receber, segue inconsistencia a baixo para analise:" + CRLF
		cTxtFwErro := "Houve erro na inclusão da movimentação a receber, segue inconsistencia a baixo para analise:" + CRLF
		aLogErro := GetAutoGRLog()
		For nAux := 1 To Len(aLogErro)
			cTextoErro += aLogErro[nAux] + CRLF
			cTxtFwErro += aLogErro[nAux] + CRLF
		Next
	Else

		//Edson Bella - 10/11/2026 - Após a inclusão do movimento bancário pelo FINA100,
		//grava E5_ORIGEM/FK5_ORIGEM com o nome do programa (F0143201), pois a rotina
		//padrão grava a sua própria origem no movimento.
		
		If !fGrvOrigem(cMV_PAR08, cMV_PAR05, cMV_PAR06, cMV_PAR07, dDtCredit, nBaixas)
			cTextoErro += "ATENCAO: movimento bancario do lote " + cMV_PAR08 + " nao localizado para gravar ORIGEM = F0143201." + CRLF
		EndIf

	EndIf
ENDIF

cTextoErro += 'Dos [' + cValToChar(nTotal) + '] registros, foram processados [' + cValToChar(nTotMarc) + '] registros' + CRLF
cTextoErro += 'Motivo de Baixa: ' + cMotBx + ' / Gera Movimento Bancário: ' + IIf(lGeraMov, "Sim", "Não") + CRLF
cTextoErro += 'Número do Lote:' +cMV_PAR08 + CRLF

//MIT031 - Rollback, gravacao do log e mensagens passaram para F432AUX1 (fora da transacao)

FWRestArea(aArea)
Return cMV_PAR08

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fPosSA6
Chamado 001090 - Coloca a SA6 na ordem 1 (A6_FILIAL+A6_COD+A6_AGENCIA+A6_NUMCON) e posicionada no banco/agencia/conta
do lote. Se nao achar, nada mais e feito: a rotina padrao valida e recusa com a mensagem dela.
/*/
//-----------------------------------------------------------------------------
Static Function fPosSA6(cBco, cAge, cCta)

	SA6->(DbSetOrder(1))
	SA6->(MsSeek(xFilial("SA6") + cBco + cAge + cCta))

Return Nil

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F106VLD
Função de validação executada na marcação de um registro no browse. Impede
a marcação de títulos secundários de compensação.
@type function
@author Edson Bella - TOTVS
@since 04/12/2025
/*/
//-----------------------------------------------------------------------------
Static Function F106VLD()
//--- Declaração de Variáveis ---
Local lRetMk As Logical
//--- Inicialização de Variáveis ---
lRetMk := .T.
//Apenas o Registro Principal possui RECSE1 preenchido, não alterar essa validação nos processos de compensação
//e estrono.
IF (cAliasTmp)->RECSE1 == 0 //MIT031 - Tipo Processo fixo (Baixa em Lote)
	FWAlertWarning("Apenas o Registro principal na compensação, pode ser marcado!", "Aviso")
	lRetMk := .F.
ENDIF

Return lRetMk


//-----------------------------------------------------------------------------
/*/{Protheus.doc} ZSelEmp432
Tela para seleção de Empresas (4 primeiros dígitos da filial da SM0),
excluindo registros iniciados com '9'.
@type User Function
@author Edson Bella - TOTVS
@since 04/12/2025
@version 2.1
/*/
//-----------------------------------------------------------------------------
User Function ZSelEmp432()
//--- Declaração de Variáveis ---
Local aArea 	As Array
Local aOpc 	    As Array
Local cRet 	    As Character
Local aRet 	    As Array
Local cTitulo 	As Character
Local cSel 	    As Character
Local i         As Number
Local cValue    As Character
Local cQuery    As Character
Local aDados    As Array
//--- Inicialização de Variáveis ---
aArea 	 := FWGetArea()
aOpc 	 := {}
cRet 	 := ""
aRet 	 := {}
cTitulo  := "Seleção de Empresa"
cSel 	 := ""
i        := 0
cValue   := MV_PAR01
cQuery   := ""
aDados   := {}

// A função só é acionada se o campo estiver vazio
If empty(cValue)

	// 1. Monta a query para buscar os dados já filtrados e agrupados da SM0
	cQuery := "SELECT DISTINCT SUBSTR(M0_CODFIL, 1, 4) AS EMPRESA, MAX(M0_FILIAL) AS NOME "
	cQuery += "  FROM " + RetSqlName("SM0")
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += "   AND SUBSTR(M0_CODFIL, 1, 1) <> '9' "
	cQuery += " GROUP BY SUBSTR(M0_CODFIL, 1, 4) "
	cQuery += " ORDER BY 1 "

	// Executa a query
	TCSqlToArr(ChangeQuery(cQuery), @aDados)

	// 2. Prepara os arrays para a tela de seleção F_Opcoes
	If !Empty(aDados)
		For i := 1 To Len(aDados)
			// Adiciona a descrição (M0_FILIAL) para o usuário ver
			aAdd(aOpc, aDados[i, 2])
			// Concatena os códigos (4 primeiros dígitos do M0_CODFIL)
			cRet += Alltrim(aDados[i, 1])
		Next i
	Endif

	// 3. Chama a tela de opções com seleção múltipla
	If F_Opcoes(@aRet, cTitulo, aOpc, cRet, 12, 49, .F., 4, 999, .T.)
		If !empty(aRet)
			// 4. Concatena os códigos selecionados em uma única string
			For i := 1 to len(aRet)
				cSel += AllTrim(aRet[i]) + ","
			Next
			// Remove a última vírgula e atualiza o campo na tela
			MV_PAR01 := Left(cSel, Len(cSel)-1)
		EndIf
	Endif
Endif

FWRestArea(aArea)

Return(.T.)

/*/{Protheus.doc} DBLCLICK
Marcacao individual (duplo clique) de um registro do browse
@type function
@version  12.1.2210
@author Edson Bella - TOTVS
@since 08/12/2025
/*/
Static Function DBLCLICK(oMark,cTipo)

fMarcaReg(oMark, cTipo, .F.)
fAtuTotais(oMark)

Return .T.

/*/{Protheus.doc} fAllMark
Marca/desmarca todos os registros do browse (clique no cabecalho).
Se houver algum registro desmarcado, marca todos; senao, desmarca todos.
@type function
/*/
Static Function fAllMark(oMark, cTipo)
Local cAlias  := oMark:Alias()
Local aAreaMk := (cAlias)->(GetArea())
Local lMarcar := .F.

(cAlias)->(DbGoTop())
While !(cAlias)->(EoF())
	If !oMark:IsMark()
		lMarcar := .T.
		Exit
	EndIf
	(cAlias)->(DbSkip())
EndDo

(cAlias)->(DbGoTop())
While !(cAlias)->(EoF())
	If oMark:IsMark() <> lMarcar
		fMarcaReg(oMark, cTipo, .T.)
	EndIf
	(cAlias)->(DbSkip())
EndDo

RestArea(aAreaMk)
fAtuTotais(oMark)

Return .T.

/*/{Protheus.doc} fMarcaReg
Marca/desmarca o registro posicionado e atualiza os acumuladores.
lLote = .T. -> nao abre a tela de valor (usa o saldo integral do titulo)
@type function
/*/
Static Function fMarcaReg(oMark, cTipo, lLote)
Local cAlias   := oMark:Alias()
Local nVlrBx   := 0
Local nCredito := 0

If !oMark:IsMark()

	If cTipo == 'RA'
		SE1->(DbGoTo((cAliasRA)->RECSE1))
		nCredito := SE1->E1_SALDO //pega saldo original do registro
		nVlrBx   := IIf(lLote, nCredito, fDupClique(nCredito))
	ElseIf cTipo == 'CP'
		SE2->(DbGoTo((cAliasCP)->RECSE2))
		nCredito := SE2->E2_SALDO //pega saldo original do registro
		nVlrBx   := IIf(lLote, nCredito, fDupClique(nCredito))
	Else // CR
		SE1->(DbGoTo((cAliasTmp)->RECSE1))
		nCredito := SE1->E1_SALDO //pega saldo original do registro
		nVlrBx   := nCredito
	EndIf

	If nVlrBx == 0
		//cancelou a operação
		Return .F.
	EndIf

	RecLock(cAlias, .F.)
	(cAlias)->OK := oMark:Mark()
	If cTipo == 'CP'
		(cAlias)->E2_SALDO2 := nVlrBx
		(cAlias)->E2_SALDO3 := nCredito - nVlrBx
	ElseIf cTipo == 'RA'
		(cAlias)->E1_SALDO2 := nVlrBx
		(cAlias)->E1_SALDO3 := nCredito - nVlrBx
	Else
		(cAlias)->E1_SALDO  := nVlrBx
	EndIf
	(cAlias)->(MsUnLock())

	If cTipo == 'CR'
		++nQtTotal
		nVlTotal += nVlrBx
	ElseIf cTipo == 'RA'
		++nQtTtlRA
		nVlTtlRA += nVlrBx
	Else
		++nQtTtlCP
		nVlTtlCP += nVlrBx
	EndIf

Else

	If cTipo == 'CR'
		--nQtTotal
		nVlTotal -= (cAliasTmp)->E1_SALDO
	ElseIf cTipo == 'RA'
		--nQtTtlRA
		nVlTtlRA -= (cAliasRA)->E1_SALDO2
		SE1->(DbGoTo((cAliasRA)->RECSE1))
		nCredito := SE1->E1_SALDO
	Else
		--nQtTtlCP
		nVlTtlCP -= (cAliasCP)->E2_SALDO2
		SE2->(DbGoTo((cAliasCP)->RECSE2))
		nCredito := SE2->E2_SALDO
	EndIf

	RecLock(cAlias, .F.)
	(cAlias)->OK := ""
	If cTipo == 'CP'
		(cAlias)->E2_SALDO2 := 0
		(cAlias)->E2_SALDO3 := nCredito
	ElseIf cTipo == 'RA'
		(cAlias)->E1_SALDO2 := 0
		(cAlias)->E1_SALDO3 := nCredito
	EndIf
	(cAlias)->(MsUnLock())

EndIf

Return .T.

/*/{Protheus.doc} fAtuTotais
Recalcula os totais e forca o repaint de cada GET do rodape
@type function
/*/
Static Function fAtuTotais(oMark)

Local lMostraBco := (nVlrBanco > 0) //MIT031 - sem Valor Banco: dispensa conferencia de saldo

nVlrFinal := (nVlTotal - nVlTtlRA - nVlTtlCP)
nSldBanco := IIf(lMostraBco, nVlrBanco - nVlrFinal, 0)

//MIT031 - Sem Valor Banco o subtotalizador exibe somente quantidades e somas dos titulos
AEval({oSayBco, oVlrBco, oSaySld, oSldBco}, ;
      {|o| IIf(ValType(o) == "O", IIf(lMostraBco, o:Show(), o:Hide()), Nil)})

If ValType(oMark) == "O"
	oMark:Refresh()
EndIf

AEval({oVarQtdT, oVlTotal, oVarQtdRA, oVlTtlRA, oVarQtdCP, oVlTtlCP, ;
       oVlrFinal, oVlrBco, oSldBco}, {|o| IIf(ValType(o) == "O", o:Refresh(), Nil)})

If ValType(oPanelDown) == "O"
	oPanelDown:Refresh()
EndIf

Return


Static Function xSelRANCC(_lLimpa)
//--- Declaração de Variáveis ---
Local cQryDados  As Character
Local nTotal     As Number
Local nAtual     As Number
Local _cTitCo    As Character
Local cFiltroFil As Character
Local cQryRel    As Character
Local aRet       As Array

//MIT031 - Aba NCC/RA so disponivel para motivo de carteira A (Ambos) ou R (Receber)
If !fAbaOk("RA")
	FWAlertWarning("O Motivo de Baixa " + AllTrim(cMotLote) + " não permite NCC/RA (carteira " + cCartMot + ").", "Aviso")
	Return
EndIf

IF !xGetParams(@aRet, ".F.")
	Return
ENDIF
fAtuVlBco()
//--- Inicialização de Variáveis ---
cQryDados := ''
nTotal    := 0
nAtual    := 0
_cTitCo   := ""
cFiltroFil:= StrTran(MV_PAR01, " ", "")
cFiltroFil:= "'" + StrTran(cFiltroFil, ",", "','") + "'"

If _lLimpa
	(cAliasRA)->(AvZap())
	nQtTtlRA := 0
	nVlTtlRA := 0
End

_aParInf := { 2,MV_PAR15,MV_PAR16,MV_PAR17,MV_PAR18,MV_PAR19,MV_PAR20}
u_ZCREXECREL( XFILIAL("ZCR"), SuperGetMV("FS_C017651",.F.,"000010"), 0) // 0 = _aparinf preenchido
cQryRel := U_ExecFilAvanc( .f.)//------------ FILTRO AVANCADO ------------

If !Empty(MV_PAR02)
	cQryRel += " AND SE1.E1_XDIVIS = '"+MV_PAR02+"' "+ CRLF
Endif

cQryDados += "SELECT DISTINCT"+ CRLF
cQryDados += "  SE1.E1_FILORIG AS FILORIG, SE1.E1_FILIAL AS XEMP, SE1.E1_XDIVIS AS XDIVIS, SE1.E1_PREFIXO AS PREFIXO, SE1.E1_NUM AS NUMERO, SE1.E1_TIPO AS TIPO,  SE1.E1_CLIENTE AS CLIENTE, "+ CRLF
cQryDados += "  SE1.E1_LOJA AS LOJA, SE1.E1_SALDO AS SALDO, SE1.E1_EMISSAO AS EMISSAO, SE1.E1_VALOR AS VALOR, SE1.R_E_C_N_O_ RECSE1, SE1.E1_PARCELA AS PARCELA, E1_NUM||E1_TIPO ||E1_LOJA AS DOCUMENTO,"+ CRLF
cQryDados += "  SE1.E1_NOMCLI, SE1.E1_XNUMATR, SE1.E1_XREFER, SE1.E1_XTPSAP, SE1.E1_BAIXA, " + CRLF // CAMPOS NOVOS
cQryDados += "  2 AS ORIGEM "+ CRLF
cQryDados += "FROM "+RetSqlName("SE1")+" SE1 "+ CRLF
cQryDados += "WHERE "+ CRLF
cQryDados += " SE1.E1_TIPO IN ('NCC','RA') "+ CRLF
cQryDados += " AND SE1.E1_SALDO > 0 "+ CRLF
cQryDados += " AND SE1.D_E_L_E_T_ = ' ' "+ CRLF
cQryDados += " AND SE1.E1_EMISSAO BETWEEN '"+dtos(MV_PAR03)+"' AND '"+dtos(MV_PAR04)+"' "+ CRLF
//cQryDados += " AND SE1.E1_XBLQREC = 'A' "+ CRLF
cQryDados += cQryRel + CRLF

IF Select("QRYDADTMP") > 0
	QRYDADTMP->(DbCloseArea())
ENDIF

dbUseArea(.T.,"TOPCONN",TcGenQry(,,ChangeQuery(cQryDados)),'QRYDADTMP',.F.,.T.)

DbSelectArea('QRYDADTMP')
Count to nTotal
ProcRegua(nTotal)
QRYDADTMP->(DbGoTop())

While !QRYDADTMP->(EoF())
	nAtual++
	IncProc('Analisando registro ' + cValToChar(nAtual) + ' de ' + cValToChar(nTotal) + '...')

	RecLock(cAliasRA, .T.)
	(cAliasRA)->OK          := If(QRYDADTMP->ORIGEM == 2, cMarcaZ0, "")
	(cAliasRA)->E1_FILORIG  := QRYDADTMP->FILORIG
	(cAliasRA)->E1_FILIAL   := QRYDADTMP->XEMP
	(cAliasRA)->E1_XDIVIS   := QRYDADTMP->XDIVIS
	(cAliasRA)->REGCON      := If(QRYDADTMP->ORIGEM == 2, _cTitCo, "")
	(cAliasRA)->E1_PREFIXO  := QRYDADTMP->PREFIXO
	(cAliasRA)->E1_NUM      := QRYDADTMP->NUMERO
	(cAliasRA)->E1_TIPO     := QRYDADTMP->TIPO
	(cAliasRA)->E1_PARCELA  := QRYDADTMP->PARCELA
	(cAliasRA)->E1_CLIENTE  := QRYDADTMP->CLIENTE
	(cAliasRA)->E1_LOJA     := QRYDADTMP->LOJA
	(cAliasRA)->E1_XNOME    := QRYDADTMP->E1_NOMCLI
	(cAliasRA)->E1_EMISSAO  := Stod(QRYDADTMP->EMISSAO)
	(cAliasRA)->E1_VALOR    := QRYDADTMP->VALOR
	//(cAliasRA)->E1_SALDO    := QRYDADTMP->SALDO
	(cAliasRA)->E1_SALDO2   := 0
	(cAliasRA)->E1_SALDO3   := QRYDADTMP->SALDO
	(cAliasRA)->RECSE1      := QRYDADTMP->RECSE1
	(cAliasRA)->E1_BAIXA    := Stod(QRYDADTMP->E1_BAIXA)
	(cAliasRA)->E1_XNUMATR  := QRYDADTMP->E1_XNUMATR
	(cAliasRA)->E1_XREFER   := QRYDADTMP->E1_XREFER
	(cAliasRA)->E1_XTPSAP   := QRYDADTMP->E1_XTPSAP
	(cAliasRA)->(MsUnlock())

	QRYDADTMP->(DbSkip())
EndDo


(cAliasRA)->(dbGoTop())

RefreshAll()

QRYDADTMP->(DbCloseArea())
(cAliasTmp)->(DbGoTop())

If _lLimpa
	aColRA   := fCriaCols("RA")
	RefreshAll()
	fAtuTotais(oMarkRA)
End

Return


Static Function xSelCP(_lLimpa)
//--- Declaração de Variáveis ---
Local cQryDados  As Character
Local nTotal     As Number
Local nAtual     As Number
Local _cTitCo    As Character
Local cFiltroFil As Character
Local cQryRel    As Character
Local aRet       As Array

//MIT031 - Aba Contas a Pagar so disponivel para motivo de carteira A (Ambos) ou P (Pagar)
If !fAbaOk("CP")
	FWAlertWarning("O Motivo de Baixa " + AllTrim(cMotLote) + " não permite Contas a Pagar (carteira " + cCartMot + ").", "Aviso")
	Return
EndIf

IF !xGetParams(@aRet, ".F.")
	Return
ENDIF
fAtuVlBco()
//--- Inicialização de Variáveis ---
cQryDados := ''
nTotal    := 0
nAtual    := 0
_cTitCo   := ""
cFiltroFil:= StrTran(MV_PAR01, " ", "")
cFiltroFil:= "'" + StrTran(cFiltroFil, ",", "','") + "'"

If _lLimpa
	(cAliasCP)->(AvZap())
	nQtTtlCP := 0
	nVlTtlCP := 0
End

_aParInf := { 2,MV_PAR15,MV_PAR16,MV_PAR17,MV_PAR18,MV_PAR19,MV_PAR20}
u_ZAPEXECREL( XFILIAL("ZAP"), SuperGetMV("COA_01440A",.F.,"000006"), 0) // 0 = _aparinf preenchido
cQryRel := U_ExecFilAvanc( .f.)//------------ FILTRO AVANCADO ------------


cQryDados += "SELECT DISTINCT"+ CRLF
cQryDados += "  SE2.E2_FILORIG AS FILORIG, SE2.E2_FILIAL AS XEMP, SE2.E2_PREFIXO AS PREFIXO, SE2.E2_NUM AS NUMERO, SE2.E2_TIPO AS TIPO,  SE2.E2_FORNECE AS FORNECE, "+ CRLF
cQryDados += "  SE2.E2_LOJA AS LOJA, SE2.E2_SALDO AS SALDO, SE2.E2_EMISSAO AS EMISSAO, SE2.E2_VALOR AS VALOR, SE2.R_E_C_N_O_ RECSE2, SE2.E2_PARCELA AS PARCELA, E2_NUM||E2_TIPO ||E2_LOJA AS DOCUMENTO,"+ CRLF
cQryDados += "  SE2.E2_NOMFOR, SE2.E2_XNUMATR, SE2.E2_XREFERE, SE2.E2_XTPSAP, SE2.E2_BAIXA, " + CRLF // CAMPOS NOVOS
cQryDados += "  2 AS ORIGEM "+ CRLF
cQryDados += "FROM "+RetSqlName("SE2")+" SE2 "+ CRLF
cQryDados += "WHERE "+ CRLF
cQryDados += " SE2.E2_TIPO NOT IN ('NDF','PA') "+ CRLF
cQryDados += " AND SE2.E2_SALDO > 0 "+ CRLF
cQryDados += " AND SE2.D_E_L_E_T_ = ' ' "+ CRLF
cQryDados += " AND SE2.E2_EMISSAO BETWEEN '"+dtos(MV_PAR03)+"' AND '"+dtos(MV_PAR04)+"' "+ CRLF
cQryDados += " AND E2_XBLOCKP NOT IN ('C','W') "+ CRLF
cQryDados += cQryRel + CRLF

IF Select("QRYDADTMP") > 0
	QRYDADTMP->(DbCloseArea())
ENDIF

dbUseArea(.T.,"TOPCONN",TcGenQry(,,ChangeQuery(cQryDados)),'QRYDADTMP',.F.,.T.)

DbSelectArea('QRYDADTMP')
Count to nTotal
ProcRegua(nTotal)
QRYDADTMP->(DbGoTop())

While !QRYDADTMP->(EoF())
	nAtual++
	IncProc('Analisando registro ' + cValToChar(nAtual) + ' de ' + cValToChar(nTotal) + '...')

	RecLock(cAliasCP, .T.)
	(cAliasCP)->OK          := If(QRYDADTMP->ORIGEM == 2, cMarcaZ0, "")
	(cAliasCP)->E2_FILORIG  := QRYDADTMP->FILORIG
	(cAliasCP)->E2_FILIAL   := QRYDADTMP->XEMP
	(cAliasCP)->REGCON      := If(QRYDADTMP->ORIGEM == 2, _cTitCo, "")
	(cAliasCP)->E2_PREFIXO  := QRYDADTMP->PREFIXO
	(cAliasCP)->E2_NUM      := QRYDADTMP->NUMERO
	(cAliasCP)->E2_TIPO     := QRYDADTMP->TIPO
	(cAliasCP)->E2_PARCELA  := QRYDADTMP->PARCELA
	(cAliasCP)->E2_FORNECE  := QRYDADTMP->FORNECE
	(cAliasCP)->E2_LOJA     := QRYDADTMP->LOJA
	(cAliasCP)->E2_NOMFOR   := QRYDADTMP->E2_NOMFOR
	(cAliasCP)->E2_EMISSAO  := Stod(QRYDADTMP->EMISSAO)
	(cAliasCP)->E2_VALOR    := QRYDADTMP->VALOR
	//(cAliasCP)->E2_SALDO    := QRYDADTMP->SALDO
	(cAliasCP)->E2_SALDO2   := 0
	(cAliasCP)->E2_SALDO3   := QRYDADTMP->SALDO
	(cAliasCP)->RECSE2      := QRYDADTMP->RECSE2
	(cAliasCP)->E2_BAIXA    := Stod(QRYDADTMP->E2_BAIXA)
	(cAliasCP)->E2_XNUMATR  := QRYDADTMP->E2_XNUMATR
	(cAliasCP)->E2_XREFERE  := QRYDADTMP->E2_XREFERE
	(cAliasCP)->E2_XTPSAP   := QRYDADTMP->E2_XTPSAP
	(cAliasCP)->(MsUnlock())

	QRYDADTMP->(DbSkip())
EndDo

(cAliasCP)->(dbGoTop())

RefreshAll()

If _lLimpa
	aColCP   := fCriaCols("CP")
	RefreshAll()
	fAtuTotais(oMarkCP)
End

QRYDADTMP->(DbCloseArea())
(cAliasTmp)->(DbGoTop())

Return

//Função para obter os parâmetros da tela de parâmetros
//-----------------------------------------------------------------------------
/*/{Protheus.doc} xGetParams
Tela de parametros da baixa em lote.
@history Edson Bella - TOTVS - 12/11/2026 - MIT031 - Nova ordem dos parametros:
01 Empresa, 02 Divisao, 03 Emissao Inicial, 04 Emissao Final, 05 Motivo de Baixa,
06 Gera Movimento Bancario, 07 Banco, 08 Agencia, 09 Conta, 10 Lote, 11 Historico,
12 Data da Baixa, 13 Data Credito, 14 Valor Banco, 15 a 20 Filtros Avancados.
Natureza (ES_NATUCR) e Tipo Processo (Baixa em Lote) ficam fora da tela.
@param aRet   , Array    , Retorno do ParamBox
@param _cEdit , Character, ".T." / ".F." - campos editaveis
@param lEdtMot, Logical  , .T. = Motivo, Gera Mov., Banco/Ag/Conta e Valor Banco editaveis
                           mesmo com _cEdit = ".F." (reabertura pelo botao Seleciona Titulos CR)
/*/
//-----------------------------------------------------------------------------
Static Function xGetParams(aRet, _cEdit, lEdtMot)
Local lRet     As Logical
Local aPergs   As Array
Local xPar1    As Character
Local xPar2    As Character
Local xPar3    As Date
Local xPar4    As Date
Local xPar5    As Character
Local nPar6    As Number
Local xPar7    As Character
Local xPar8    As Character
Local xPar9    As Character
Local xPar10   As Character
Local xPar11   As Character
Local xPar12   As Date
Local xPar13   As Date
Local xPar14   As Number
Local aFiltros As Array
Local nTamMot  As Number
Local cWhenMot As Character
Local nX       As Number
Local lHlpAuto As Logical

Default lEdtMot := .F.

_aParInf 	:= {}
cProFilFil	:= ""
c1Avancado  := ""
c1CpAvanc   := ""
c2Avancado  := ""
c2CpAvanc   := ""
c3Avancado  := ""
c3CpAvanc   := ""
c4Avancado  := ""
c4CpAvanc   := ""
c5Avancado  := ""
c5CpAvanc   := ""
c6Avancado  := ""
c6CpAvanc   := ""

//--- Inicialização de Variáveis ---
lRet     := .F.
aPergs   := {}
aRet     := {}
aFiltros := {2,2,2,2,2,2}

nTamMot  := GetSx3Cache("F7G_SIGLA","X3_TAMANHO") //Confirmar campo chave do motivo na F7G
If ValType(nTamMot) <> "N" .Or. nTamMot <= 0
	nTamMot := 3
EndIf

cWhenMot := IIf(lEdtMot, ".T.", _cEdit)

If lParLido
	//MIT031 - Reabertura: mantem os valores ja informados (perfil do usuario nao e utilizado,
	//pois a pergunta Gera Movimento Bancario deve iniciar sem selecao)
	xPar1  := MV_PAR01
	xPar2  := MV_PAR02
	xPar3  := MV_PAR03
	xPar4  := MV_PAR04
	xPar5  := MV_PAR05
	nPar6  := fIdxGera(cGeraMov)
	xPar7  := MV_PAR07
	xPar8  := MV_PAR08
	xPar9  := MV_PAR09
	xPar10 := MV_PAR10
	xPar11 := MV_PAR11
	xPar12 := MV_PAR12
	xPar13 := MV_PAR13
	xPar14 := MV_PAR14
	For nX := 1 To 6
		aFiltros[nX] := &("MV_PAR" + StrZero(14 + nX, 2))
	Next nX
Else
	xPar1  := Space(100) // Aumentamos o tamanho para comportar várias filiais
	xPar2  := Space(GetSx3Cache("E1_XDIVIS","X3_TAMANHO"))
	xPar3  := Ctod(Space(8))
	xPar4  := Ctod(Space(8))
	xPar5  := Space(nTamMot)
	nPar6  := 1 // Em branco: exige escolha explicita do usuario
	xPar7  := Space(GetSx3Cache("A6_COD","X3_TAMANHO"))
	xPar8  := Space(GetSx3Cache("A6_AGENCIA","X3_TAMANHO"))
	xPar9  := Space(GetSx3Cache("A6_NUMCON","X3_TAMANHO"))
	xPar10 := Space(4)
	xPar11 := Space(100)
	xPar12 := dDataBase
	xPar13 := dDataBase
	xPar14 := 0
EndIf

//Adicionando os parametros do ParamBox
aAdd(aPergs, {1,"Empresa"           , xPar1,  "", "U_ZSelEmp432()", ""	 , _cEdit, 80,  .F.})                                  //01
aAdd(aPergs, {1,"Divisão"           , xPar2, "", ".T.", "", _cEdit, 80, .F.})                                            //02
aAdd(aPergs, {1,"Emissão Inicial"   , xPar3, "", ".T.", "", _cEdit, 80, .T.})                                            //03
aAdd(aPergs, {1,"Emissão Final "    , xPar4, "", ".T.", "", _cEdit, 80, .T.})                                            //04
aAdd(aPergs, {1,"Motivo de Baixa"   , xPar5, "@!", "U_F432VMT()", IIf(fTemCpo("F7G","F7G_XBXLOT"), "F7GBXL", "F7G"), cWhenMot, 40, .T.}) //Chamado 001041: F3 so com motivos elegiveis                            //05
aAdd(aPergs, {2,"Gera Movimento Bancário", nPar6, {" ","1=Sim","2=Não"}, 60, "", .F.})                                  //06
aAdd(aPergs, {1,"Banco"           	, xPar7, "", ".T.", "SA6", "(" + cWhenMot + ") .And. U_F432WHN(1)", 40, .F.})        //07
aAdd(aPergs, {1,"Agência"           , xPar8, "", ".T.", "", "(" + cWhenMot + ") .And. U_F432WHN(1)", 50, .F.})           //08
aAdd(aPergs, {1,"Conta"           	, xPar9, "", ".T.", "", "(" + cWhenMot + ") .And. U_F432WHN(1)", 50, .F.})           //09
aAdd(aPergs, {1,"Lote"           	, xPar10, "", ".T.", "", _cEdit, 50, .F.})                                           //10
aAdd(aPergs, {1,"Historico"         , xPar11, "", ".T.", "", _cEdit, 110, .F.})                                          //11
aAdd(aPergs, {1,"Data da Baixa"     , xPar12, "", ".T.", "", _cEdit, 80, .T.})                                           //12
aAdd(aPergs, {1,"Data Crédito "     , xPar13, "", ".T.", "", _cEdit, 80, .T.})                                           //13
aAdd(aPergs, {1,"Valor Banco"       , xPar14,  cPicVlr, "Positivo()", "", "(" + cWhenMot + ") .And. U_F432WHN(2)", 80,  .F.}) //14
aAdd(aPergs, {3,"Filtro Avançado 1:", aFiltros[1], {"Sim","Não"},80,"",.F.})                                             //15
aAdd(aPergs, {3,"Filtro Avançado 2:", aFiltros[2], {"Sim","Não"},80,"",.F.})                                             //16
aAdd(aPergs, {3,"Filtro Avançado 3:", aFiltros[3], {"Sim","Não"},80,"",.F.})                                             //17
aAdd(aPergs, {3,"Filtro Avançado 4:", aFiltros[4], {"Sim","Não"},80,"",.F.})                                             //18
aAdd(aPergs, {3,"Filtro Avançado 5:", aFiltros[5], {"Sim","Não"},80,"",.F.})                                             //19
aAdd(aPergs, {3,"Filtro Avançado 6:", aFiltros[6], {"Sim","Não"},80,"",.F.})                                             //20

//MIT031 - bOk revalida motivo / Gera Mov. / Banco / Natureza.
//Edson Bella - 13/11/2026 - Perfil do usuario religado (grava os ultimos parametros por usuario).
//Novo nome de perfil (cLoad) para nao carregar o perfil antigo, gravado na ordem anterior dos parametros.
//Edson Bella - 13/11/2026 - Avisos da tela (ex.: campo obrigatorio) devem aparecer ao usuario e nao
//ir para o log do ExecAuto (GetAutoGRLog): desliga o modo automatico somente durante o ParamBox.
lHlpAuto    := lMsHelpAuto
lMsHelpAuto := .F.
lRet := ParamBox(aPergs, "Baixa em Massa/Lote CAOA - Informe os parâmetros", @aRet, {|| fTudoOk()}, , .T. /*lCentered*/, 0, 0, , "F0143201_V3" /*cLoad*/, .T. /*lCanSave*/, .T. /*lUserSave*/)
lMsHelpAuto := lHlpAuto

If lRet
	fCarMotivo()
	lParLido := .T.
EndIf

Return lRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fTrfCart
MIT031 - Transfere o titulo a receber posicionado (SE1) da cobranca bancaria para
carteira (situacao 0), via FINA060, para permitir a baixa com motivo que nao
movimenta banco (F7G_MOVBCO = N).
@param  dDtMov, Date, Data da transferencia (Data da Baixa do lote)
@return lRet  , Logical, .T. transferido / .F. erro (lMsErroAuto = .T.)
@author Edson Bella - TOTVS
@since 13/11/2026
/*/
//-----------------------------------------------------------------------------
Static Function fTrfCart(dDtMov)
Local aTit     := {}
Local cTitulo  := SE1->E1_FILIAL+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO
Local cSitAnt  := SE1->E1_SITUACA
Local cPortAnt := AllTrim(SE1->E1_PORTADO) + "/" + AllTrim(SE1->E1_AGEDEP) + "/" + AllTrim(SE1->E1_CONTA)

aTit := {	{"E1_PREFIXO"	,SE1->E1_PREFIXO				,Nil},;
			{"E1_NUM"		,SE1->E1_NUM					,Nil},;
			{"E1_PARCELA"	,SE1->E1_PARCELA				,Nil},;
			{"E1_TIPO"		,SE1->E1_TIPO					,Nil},;
			{"AUTDATAMOV"	,dDtMov							,Nil},;
			{"AUTBANCO"		,Space(Len(SE1->E1_PORTADO))	,Nil},;
			{"AUTAGENCIA"	,Space(Len(SE1->E1_AGEDEP))		,Nil},;
			{"AUTCONTA"		,Space(Len(SE1->E1_CONTA))		,Nil},;
			{"AUTSITUACA"	,"0"							,Nil},;
			{"AUTNUMBCO"	,Space(Len(SE1->E1_NUMBCO))		,Nil} }

lMsErroAuto := .F.
MSExecAuto({|a,b| FINA060(a,b)}, 2, aTit) //2 = Transferencia

If lMsErroAuto
	cTextoErro += "Erro ao transferir para carteira o título " + cTitulo + " (situação " + cSitAnt + ", portador " + cPortAnt + ")." + CRLF
	cTxtFwErro += "Erro ao transferir para carteira o título " + cTitulo + " (situação " + cSitAnt + ", portador " + cPortAnt + ")." + CRLF
Else
	cTextoErro += "Título transferido para carteira antes da baixa: " + cTitulo + " (situação anterior " + cSitAnt + ", portador " + cPortAnt + ")." + CRLF
EndIf

Return !lMsErroAuto

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fGeraOpc
MIT031 - Converte a resposta do combo Gera Movimento Bancario em "S", "N" ou "" (sem selecao).
O combo do ParamBox pode devolver a posicao (numerico) ou o conteudo (caracter).
@author Edson Bella - TOTVS
@since 12/11/2026
/*/
//-----------------------------------------------------------------------------
Static Function fGeraOpc(xVal)
Local cRet := ""
Local cAux := ""

If ValType(xVal) == "N"
	cRet := IIf(xVal == 2, "S", IIf(xVal == 3, "N", ""))
ElseIf ValType(xVal) == "C"
	cAux := Upper(Left(AllTrim(xVal), 1))
	If cAux $ "1S"  .And. !Empty(cAux)
		cRet := "S"
	ElseIf cAux $ "2N" .And. !Empty(cAux)
		cRet := "N"
	EndIf
EndIf

Return cRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fIdxGera
MIT031 - Posicao do combo Gera Movimento Bancario a partir de "S"/"N".
@author Edson Bella - TOTVS
@since 12/11/2026
/*/
//-----------------------------------------------------------------------------
Static Function fIdxGera(cOpc)
Return IIf(cOpc == "S", 2, IIf(cOpc == "N", 3, 1))

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fLeMotivo
MIT031 - Le a carteira (F7G_CART) e a movimentacao bancaria (F7G_MOVBCO) do motivo.
@return aRet, Array, {cCarteira (A/R/P), cMovBanco (S/N)} - vazios se nao localizado
@author Edson Bella - TOTVS
@since 12/11/2026
/*/
//-----------------------------------------------------------------------------
Static Function fLeMotivo(cMot)
Local aArea := FWGetArea()
Local aRet  := {"", ""}
Local cMov  := ""

If !Empty(cMot)
	DbSelectArea("F7G")
	F7G->(DbSetOrder(1)) //Confirmar indice 1: F7G_FILIAL + codigo do motivo
	If F7G->(MsSeek(xFilial("F7G") + cMot))
		cMov := Upper(AllTrim(F7G->F7G_MOVBCO))
		cMov := IIf(cMov == "1", "S", IIf(cMov == "2", "N", cMov))
		aRet := {Upper(AllTrim(F7G->F7G_CART)), cMov}
	EndIf
EndIf

FWRestArea(aArea)
Return aRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fCarMotivo
MIT031 - Atualiza as variaveis de controle a partir de MV_PAR05 (Motivo) e MV_PAR06 (Gera Mov.).
@author Edson Bella - TOTVS
@since 12/11/2026
/*/
//-----------------------------------------------------------------------------
Static Function fCarMotivo()
Local aMot := fLeMotivo(MV_PAR05)

cMotLote := MV_PAR05
cCartMot := aMot[1]
cMovBcoM := aMot[2]
cGeraMov := fGeraOpc(MV_PAR06)

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F432VMT
MIT031 - Validacao do campo Motivo de Baixa (deve existir no cadastro F7G).
@author Edson Bella - TOTVS
@since 12/11/2026
/*/
//-----------------------------------------------------------------------------
User Function F432VMT()
Local aMot := {}

If Empty(MV_PAR05)
	Return .T. //Obrigatoriedade tratada pelo ParamBox
EndIf

aMot := fLeMotivo(MV_PAR05)
If Empty(aMot[1])
	FWAlertWarning("Motivo de Baixa " + AllTrim(MV_PAR05) + " não cadastrado (F7G).", "Atenção")
	Return .F.
EndIf

//Chamado 001041 (GAP227) - somente motivo habilitado para a Baixa em Massa/Lote CAOA
If !fMotElegivel(MV_PAR05)
	Return .F.
EndIf

Return .T.

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F432WHN
MIT031 - When dos campos da tela de parametros.
nOpc = 1: Banco/Agencia/Conta - desabilitados somente com F7G_MOVBCO = N e Gera Mov. = Nao
nOpc = 2: Valor Banco         - habilitado somente com Gera Mov. = Sim
@author Edson Bella - TOTVS
@since 12/11/2026
/*/
//-----------------------------------------------------------------------------
User Function F432WHN(nOpc)
Local aMot  := fLeMotivo(MV_PAR05)
Local cGera := fGeraOpc(MV_PAR06)
Local lRet  := .T.

If nOpc == 1
	lRet := !(aMot[2] == "N" .And. cGera == "N")
ElseIf nOpc == 2
	lRet := (cGera == "S")
EndIf

Return lRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fTudoOk
MIT031 - Validacao do botao OK da tela de parametros.
@author Edson Bella - TOTVS
@since 12/11/2026
/*/
//-----------------------------------------------------------------------------
Static Function fTudoOk()
fCarMotivo()
Return fVldRegras()

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fVldRegras
MIT031 - Regras Motivo x Gera Movimento Bancario x Banco x Natureza.
@author Edson Bella - TOTVS
@since 12/11/2026
/*/
//-----------------------------------------------------------------------------
Static Function fVldRegras()
Local cNatur := ""
Local lBcoOb := .F.

If Empty(cMotLote) .Or. Empty(cCartMot)
	FWAlertWarning("Informe um Motivo de Baixa válido (cadastro F7G).", "Atenção")
	Return .F.
EndIf

//Chamado 001041 (GAP227) - revalida a elegibilidade do motivo (F7G_XBXLOT) antes de processar
If !fMotElegivel(cMotLote)
	Return .F.
EndIf

If !(cCartMot $ "A/R/P")
	FWAlertWarning("Carteira do Motivo de Baixa " + AllTrim(cMotLote) + " inválida (F7G_CART = " + cCartMot + ").", "Atenção")
	Return .F.
EndIf

If Empty(cGeraMov)
	FWAlertWarning("Selecione Sim ou Não em Gera Movimento Bancário.", "Atenção")
	Return .F.
EndIf

//Trava contra duplicidade: baixas individuais ja movimentam banco
If cMovBcoM == "S" .And. cGeraMov == "S"
	FWAlertWarning("Escolha um Motivo de Baixa que não gera movimentação bancária", "Atenção")
	Return .F.
EndIf

//Banco/Agencia/Conta obrigatorios sempre que houver movimentacao bancaria (individual ou consolidada)
lBcoOb := !(cMovBcoM == "N" .And. cGeraMov == "N")
If lBcoOb
	If Empty(MV_PAR07) .Or. Empty(MV_PAR08) .Or. Empty(MV_PAR09)
		FWAlertWarning("Banco, Agência e Conta são obrigatórios para este Motivo de Baixa / Gera Movimento Bancário.", "Atenção")
		Return .F.
	EndIf
	SA6->(DbSetOrder(1)) //A6_FILIAL+A6_COD+A6_AGENCIA+A6_NUMCON
	If !SA6->(MsSeek(xFilial("SA6") + MV_PAR07 + MV_PAR08 + MV_PAR09))
		FWAlertWarning("Banco/Agência/Conta não cadastrados (SA6).", "Atenção")
		Return .F.
	EndIf
EndIf

//Chamado 001041 (GAP227) - Motivo que nao movimenta banco + Gera Mov. = Sim (modalidade 1): a contabilizacao
//da baixa usa a conta do banco pelo Banco Emp (A6_XBCOEM), que precisa ser unico na filial e ter conta contabil
_cF432Bco := ""
_cF432Fil := ""
If cMovBcoM == "N" .And. cGeraMov == "S"
	If !fVldBcoEmp()
		Return .F.
	EndIf
EndIf

//Natureza do consolidado: consultada/validada somente com Gera Movimento Bancario = Sim
If cGeraMov == "S"
	cNatur := SuperGetMV("ES_NATUCR", .F., "")
	If Empty(cNatur)
		FWAlertWarning("Parâmetro ES_NATUCR (Natureza do movimento bancário consolidado) não preenchido.", "Atenção")
		Return .F.
	EndIf
	SED->(DbSetOrder(1)) //ED_FILIAL+ED_CODIGO
	If !SED->(MsSeek(xFilial("SED") + PadR(cNatur, Len(SED->ED_CODIGO)))) .Or. ;
	   (SED->(FieldPos("ED_MSBLQL")) > 0 .And. SED->ED_MSBLQL == "1")
		FWAlertWarning("Natureza " + AllTrim(cNatur) + " do parâmetro ES_NATUCR inválida ou bloqueada.", "Atenção")
		Return .F.
	EndIf
EndIf

Return .T.

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fAbaOk
MIT031 - Indica se a aba (CR / RA / CP) e permitida pela carteira do motivo (F7G_CART).
A = Ambos (CR, NCC/RA e CP) / R = Receber (CR e NCC/RA) / P = Pagar (CP)
@author Edson Bella - TOTVS
@since 12/11/2026
/*/
//-----------------------------------------------------------------------------
Static Function fAbaOk(cTipo)
Local lRet := .F.

If cCartMot == "A"
	lRet := .T.
ElseIf cCartMot == "R"
	lRet := (cTipo $ "CR/RA")
ElseIf cCartMot == "P"
	lRet := (cTipo == "CP")
EndIf

Return lRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fAplCart
MIT031 - Habilita/desabilita abas e botoes conforme a carteira do motivo e descarta os
titulos que ficaram incompativeis apos a troca do motivo.
@author Edson Bella - TOTVS
@since 12/11/2026
/*/
//-----------------------------------------------------------------------------
Static Function fAplCart()
Local lCR := fAbaOk("CR")
Local lRA := fAbaOk("RA")
Local lCP := fAbaOk("CP")

//Descarta titulos de abas que ficaram incompativeis com a nova carteira
If !lCR .And. Type("cAliasTmp") == "C" .And. Select(cAliasTmp) > 0
	(cAliasTmp)->(AvZap())
	nQtTotal := 0
	nVlTotal := 0
EndIf
If !lRA .And. Type("cAliasRA") == "C" .And. Select(cAliasRA) > 0
	(cAliasRA)->(AvZap())
	nQtTtlRA := 0
	nVlTtlRA := 0
EndIf
If !lCP .And. Type("cAliasCP") == "C" .And. Select(cAliasCP) > 0
	(cAliasCP)->(AvZap())
	nQtTtlCP := 0
	nVlTtlCP := 0
EndIf

If ValType(oFolder) == "O"
	oFolder:aEnable(1, lCR)
	oFolder:aEnable(2, lRA)
	oFolder:aEnable(3, lCP)
	oFolder:SetOption(IIf(lCR, 1, IIf(lRA, 2, 3)))
EndIf

If ValType(oTButton3) == "O"
	IIf(lRA, oTButton3:Enable(), oTButton3:Disable())
EndIf
If ValType(oTButton4) == "O"
	IIf(lCP, oTButton4:Enable(), oTButton4:Disable())
EndIf

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fAtuVlBco
MIT031 - Valor Banco considerado somente com Gera Movimento Bancario = Sim.
Com Nao, qualquer valor informado anteriormente e desconsiderado.
@author Edson Bella - TOTVS
@since 12/11/2026
/*/
//-----------------------------------------------------------------------------
Static Function fAtuVlBco()

If Type("nVlrBanco") == "N"
	nVlrBanco := IIf(cGeraMov == "S" .And. ValType(MV_PAR14) == "N", MV_PAR14, 0)
EndIf

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fCalcLiq
MIT031 - Calcula o valor liquido do lote a partir dos registros marcados
(CR - NCC/RA - CP), sem depender dos acumuladores da tela.
@param nQtdMarc, Number, (referencia) quantidade de titulos marcados
@param nQtdInc , Number, (referencia) marcados em abas incompativeis com o motivo
@author Edson Bella - TOTVS
@since 12/11/2026
/*/
//-----------------------------------------------------------------------------
Static Function fCalcLiq(nQtdMarc, nQtdInc)
Local aArea  := FWGetArea()
Local aAreaT := (cAliasTmp)->(GetArea())
Local aAreaR := (cAliasRA)->(GetArea())
Local aAreaC := (cAliasCP)->(GetArea())
Local nLiq   := 0

nQtdMarc := 0
nQtdInc  := 0

(cAliasTmp)->(DbGoTop())
While !(cAliasTmp)->(EoF())
	If oMarkBrowse:IsMark()
		nLiq += (cAliasTmp)->E1_SALDO
		nQtdMarc++
		nQtdInc += IIf(fAbaOk("CR"), 0, 1)
	EndIf
	(cAliasTmp)->(DbSkip())
EndDo

(cAliasRA)->(DbGoTop())
While !(cAliasRA)->(EoF())
	If oMarkRA:IsMark()
		nLiq -= (cAliasRA)->E1_SALDO2
		nQtdMarc++
		nQtdInc += IIf(fAbaOk("RA"), 0, 1)
	EndIf
	(cAliasRA)->(DbSkip())
EndDo

(cAliasCP)->(DbGoTop())
While !(cAliasCP)->(EoF())
	If oMarkCP:IsMark()
		nLiq -= (cAliasCP)->E2_SALDO2
		nQtdMarc++
		nQtdInc += IIf(fAbaOk("CP"), 0, 1)
	EndIf
	(cAliasCP)->(DbSkip())
EndDo

RestArea(aAreaC)
RestArea(aAreaR)
RestArea(aAreaT)
FWRestArea(aArea)
Return nLiq

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fVldLote
MIT031 - Validacoes executadas ao clicar em "Processa Baixas", antes de gravar
qualquer baixa ou movimento bancario.
@author Edson Bella - TOTVS
@since 12/11/2026
/*/
//-----------------------------------------------------------------------------
Static Function fVldLote()
Local nLiq     := 0
Local nQtdMarc := 0
Local nQtdInc  := 0

fCarMotivo()
fAtuVlBco()

If !fVldRegras()
	Return .F.
EndIf

nLiq := fCalcLiq(@nQtdMarc, @nQtdInc)

If nQtdMarc == 0
	FWAlertWarning("Nenhum título selecionado para baixa.", "Atenção")
	Return .F.
EndIf

If nQtdInc > 0
	FWAlertWarning("Existem títulos selecionados incompatíveis com a carteira do Motivo de Baixa " + AllTrim(cMotLote) + ".", "Atenção")
	Return .F.
EndIf

If cGeraMov == "S"
	//Vale tambem para Valor Banco em branco e para lotes exclusivos de Contas a Pagar
	If Round(nLiq, 2) <= 0
		FWAlertWarning("O valor líquido do lote deve ser maior que zero para gerar o movimento bancário consolidado. " + ;
		               "Revise os títulos selecionados ou selecione Não em Gera Movimento Bancário para processar a baixa sem movimentação bancária.", "Atenção")
		Return .F.
	EndIf

	//Conferencia de saldo somente quando o Valor Banco foi informado
	If nVlrBanco > 0 .And. Round(nVlrBanco - nLiq, 2) <> 0
		FWAlertWarning("Saldo deve ser zerado!", "Atenção")
		Return .F.
	EndIf
EndIf

Return .T.


Static Function SetFields(cOpt)
Local aRet As Array
aRet := {}

IF cOpt = 'CR' .Or. cOpt = 'RA'
	//Adiciona as colunas que serão criadas na temporária
	aAdd(aRet, { 'OK'		, 'C', 2, 0})
	aAdd(aRet, { 'E1_FILORIG', 'C', GetSx3Cache("E1_FILORIG","X3_TAMANHO"), 0})
	aAdd(aRet, { 'E1_FILIAL'	, 'C', GetSx3Cache("E1_FILIAL" ,"X3_TAMANHO"), 0})
	aAdd(aRet, { 'E1_XDIVIS'	, 'C', GetSx3Cache("E1_XDIVIS" ,"X3_TAMANHO"), 0})
	aAdd(aRet, { 'REGCON'    , 'C', 20, 0, ''})
	aAdd(aRet, { 'E1_PREFIXO', 'C', GetSx3Cache("E1_PREFIXO","X3_TAMANHO"), 0})
	aAdd(aRet, { 'E1_NUM'	, 'C', GetSx3Cache("E1_NUM"    ,"X3_TAMANHO"), 0})
	aAdd(aRet, { 'E1_TIPO'	, 'C', GetSx3Cache("E1_TIPO"   ,"X3_TAMANHO"), 0})
	aAdd(aRet, { 'E1_PARCELA', 'C', GetSx3Cache("E1_PARCELA","X3_TAMANHO"), 0})
	aAdd(aRet, { 'E1_CLIENTE', 'C', GetSx3Cache("E1_CLIENTE","X3_TAMANHO"), 0})
	aAdd(aRet, { 'E1_LOJA'	, 'C', GetSx3Cache("E1_LOJA"   ,"X3_TAMANHO"), 0})
	aAdd(aRet, { 'E1_XNOME'	, 'C', GetSx3Cache("A1_NOME"   ,"X3_TAMANHO"), 0})
	aAdd(aRet, { 'E1_EMISSAO', 'D', GetSx3Cache("E1_EMISSAO","X3_TAMANHO"), 0})
	aAdd(aRet, { 'E1_VALOR'	, 'N', GetSx3Cache("E1_VALOR"  ,"X3_TAMANHO"), 2})
	aAdd(aRet, { 'E1_BAIXA',   'D', GetSx3Cache("E1_BAIXA",  "X3_TAMANHO"), 0})
	aAdd(aRet, { 'E1_XNUMATR', 'C', GetSx3Cache("E1_XNUMATR","X3_TAMANHO"), 0})
	aAdd(aRet, { 'E1_XREFER',  'C', GetSx3Cache("E1_XREFER", "X3_TAMANHO"), 0})
	aAdd(aRet, { 'E1_XTPSAP',  'C', GetSx3Cache("E1_XTPSAP", "X3_TAMANHO"), 0})
	aAdd(aRet, { 'E1_SALDO'	, 'N', GetSx3Cache("E1_SALDO" ,"X3_TAMANHO"), 2})
	aAdd(aRet, { 'E1_SALDO2'	, 'N', GetSx3Cache("E1_SALDO" ,"X3_TAMANHO"), 2})
	aAdd(aRet, { 'E1_SALDO3'	, 'N', GetSx3Cache("E1_SALDO" ,"X3_TAMANHO"), 2})
	aAdd(aRet, { 'RECSE1'	, 'N', 15, 0})
ELSEIF cOpt == "CP"
	//Adiciona as colunas que serão criadas na temporária
	aAdd(aRet, { 'OK'		, 'C', 2, 0})
	aAdd(aRet, { 'E2_FILORIG', 'C', GetSx3Cache("E2_FILORIG","X3_TAMANHO"), 0})
	aAdd(aRet, { 'E2_FILIAL'	, 'C', GetSx3Cache("E2_FILIAL" ,"X3_TAMANHO"), 0})
	aAdd(aRet, { 'E2_PREFIXO', 'C', GetSx3Cache("E2_PREFIXO","X3_TAMANHO"), 0})
	aAdd(aRet, { 'E2_NUM'	, 'C', GetSx3Cache("E2_NUM"    ,"X3_TAMANHO"), 0})
	aAdd(aRet, { 'E2_TIPO'	, 'C', GetSx3Cache("E2_TIPO"   ,"X3_TAMANHO"), 0})
	aAdd(aRet, { 'E2_PARCELA', 'C', GetSx3Cache("E2_PARCELA","X3_TAMANHO"), 0})
	aAdd(aRet, { 'E2_FORNECE', 'C', GetSx3Cache("E2_FORNECE","X3_TAMANHO"), 0})
	aAdd(aRet, { 'E2_NOMFOR', 'C', GetSx3Cache("E2_NOMFOR","X3_TAMANHO"), 0})
	aAdd(aRet, { 'REGCON'    , 'C', 20, 0, ''})
	aAdd(aRet, { 'E2_LOJA'	, 'C', GetSx3Cache("E2_LOJA"   ,"X3_TAMANHO"), 0})
	aAdd(aRet, { 'E2_EMISSAO', 'D', GetSx3Cache("E2_EMISSAO","X3_TAMANHO"), 0})
	aAdd(aRet, { 'E2_VALOR'	, 'N', GetSx3Cache("E2_VALOR"  ,"X3_TAMANHO"), 2})
	aAdd(aRet, { 'E2_BAIXA',   'D', GetSx3Cache("E2_BAIXA",  "X3_TAMANHO"), 0})
	aAdd(aRet, { 'E2_SALDO'	, 'N', GetSx3Cache("E2_SALDO" ,"X3_TAMANHO"), 2})
	aAdd(aRet, { 'E2_SALDO2'	, 'N', GetSx3Cache("E2_SALDO" ,"X3_TAMANHO"), 2})
	aAdd(aRet, { 'E2_SALDO3'	, 'N', GetSx3Cache("E2_SALDO" ,"X3_TAMANHO"), 2})
	aAdd(aRet, { 'E2_XNUMATR', 'C', GetSx3Cache("E2_XNUMATR","X3_TAMANHO"), 0})
	aAdd(aRet, { 'E2_XREFERE',  'C', GetSx3Cache("E2_XREFERE", "X3_TAMANHO"), 0})
	aAdd(aRet, { 'E2_XTPSAP',  'C', GetSx3Cache("E2_XTPSAP", "X3_TAMANHO"), 0})
	aAdd(aRet, { 'RECSE2'	, 'N', 15, 0})
ENDIF

Return aRet


Static Function RefreshAll()

oMarkBrowse:Refresh()
oMarkRA:Refresh()
oMarkCP:Refresh()
oPanelMid:Refresh()
oPanelDown:Refresh()
oFolder:aDialogs[1]:Refresh()
oFolder:aDialogs[2]:Refresh()
oFolder:aDialogs[3]:Refresh()

Return


Static Function fDupClique(nValOrig)
Local oDlgAlt
Local oGet
Local nValor := nValOrig
Local lOK    := .F.

// Dialog pequena e centralizada
DEFINE DIALOG oDlgAlt TITLE "Informar valor da baixa" FROM 0,0 TO 150, 300 PIXEL

// Label
@ 12, 10 SAY "Valor (R$):" OF oDlgAlt PIXEL

// GET numérico com picture (ajuste o picture conforme padrão do seu ambiente)
@ 10, 40 GET oGet VAR nValor PICTURE cPicVlr OF oDlgAlt PIXEL SIZE 60, 10

// Botão OK
@ 35, 40 BUTTON "OK" OF oDlgAlt PIXEL SIZE 40, 10 ;
	ACTION ( ;
		IIf( nValor <= 0 .or. nValor > nValOrig, ;
			 (MsgAlert("Informe um valor maior que zero ou menor que o valor do saldo.","Informe valor"), oGet:SetFocus() ), ;
			( lOK := .T., oDlgAlt:End() )))

// Botão Cancelar
@ 35, 90 BUTTON "Cancelar" OF oDlgAlt PIXEL SIZE 40, 10 ;
	ACTION ( lOK := .F., oDlgAlt:End() )

ACTIVATE DIALOG oDlgAlt CENTERED

// Retorna NIL se cancelou; senão retorna o valor
Return IIf(lOK, nValor, 0)

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fGrvOrigem
Grava E5_ORIGEM e FK5_ORIGEM = "F0143201" (nome do programa) no movimento
bancário de crédito gerado pelo FINA100 para o lote.
@type function
@author Edson Bella - TOTVS
@since 10/11/2026
@history Edson Bella - TOTVS - 10/11/2026 - Gravação da origem F0143201 no movimento bancário.
@return lRet, Logical, .T. se localizou e atualizou o movimento
/*/
//-----------------------------------------------------------------------------
Static Function fGrvOrigem(cLote, cBanco, cAgencia, cConta, dData, nValor)
Local aAreaSE5 := SE5->(FWGetArea())
Local aAreaFK5 := FK5->(FWGetArea())
Local cAliasQ  := GetNextAlias()
Local cQry     := ""
Local cIdOrig  := ""
Local nRecSE5  := 0
Local lRet     := .F.

// Localiza o movimento bancário do lote (sem título vinculado, a receber)
cQry := "SELECT MAX(SE5.R_E_C_N_O_) RECSE5 "
cQry += "  FROM " + RetSqlName("SE5") + " SE5 "
cQry += " WHERE SE5.E5_FILIAL  = '" + xFilial("SE5") + "' "
cQry += "   AND SE5.E5_LOTE    = '" + cLote    + "' "
cQry += "   AND SE5.E5_BANCO   = '" + cBanco   + "' "
cQry += "   AND SE5.E5_AGENCIA = '" + cAgencia + "' "
cQry += "   AND SE5.E5_CONTA   = '" + cConta   + "' "
cQry += "   AND SE5.E5_DATA    = '" + DToS(dData) + "' "
cQry += "   AND SE5.E5_VALOR   = " + AllTrim(Str(nValor, 17, 2))
cQry += "   AND SE5.E5_RECPAG  = 'R' "
cQry += "   AND SE5.E5_NUMERO  = ' ' "
cQry += "   AND SE5.E5_TIPODOC = 'DH' "
cQry += "   AND SE5.D_E_L_E_T_ = ' ' "

MPSysOpenQuery(cQry, cAliasQ)
If !(cAliasQ)->(EoF())
	nRecSE5 := (cAliasQ)->RECSE5
EndIf
(cAliasQ)->(DbCloseArea())

If nRecSE5 > 0
	SE5->(DbGoTo(nRecSE5))
	cIdOrig := SE5->E5_IDORIG

	RecLock("SE5", .F.)
		SE5->E5_ORIGEM := "F0143201"
		//Chamado 001041 (GAP227) - consolidado do lote com modalidade 1: DH sem LP proprio (modalidade 2)
		If _cF432Ctb == "1" .And. SE5->(FieldPos("E5_XBXCTB")) > 0
			SE5->E5_XBXCTB := "2"
			SE5->E5_XBCOEM := _cF432Bco
			SE5->E5_XBXFIL := _cF432Fil
		EndIf
	SE5->(MsUnlock())

	// FK5 vinculada pelo E5_IDORIG = FK5_IDMOV
	If !Empty(cIdOrig)
		FK5->(DbSetOrder(1)) // FK5_FILIAL + FK5_IDMOV
		If FK5->(MsSeek(xFilial("FK5") + cIdOrig))
			RecLock("FK5", .F.)
				FK5->FK5_ORIGEM := "F0143201"
				If _cF432Ctb == "1" .And. FK5->(FieldPos("FK5_XBXCTB")) > 0 //Chamado 001041
					FK5->FK5_XBXCTB := "2"
					FK5->FK5_XBCOEM := _cF432Bco
					FK5->FK5_XBXFIL := _cF432Fil
				EndIf
			FK5->(MsUnlock())
		EndIf
	EndIf

	lRet := .T.
EndIf

FWRestArea(aAreaFK5)
FWRestArea(aAreaSE5)
Return lRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fTemCpo
Chamado 001041 - Indica se o campo existe no dicionario (antes do UPD a rotina segue a regra anterior).
@author Joni
@since 04/12/2026
/*/
//-----------------------------------------------------------------------------
Static Function fTemCpo(cAlias, cCampo)
Return ((cAlias)->(FieldPos(cCampo)) > 0)

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fMotElegivel
Chamado 001041 (GAP227) - O motivo de baixa precisa estar habilitado para a Baixa em Massa/Lote CAOA
(F7G_XBXLOT = S). Enquanto o campo nao existir no dicionario, todos os motivos seguem aceitos.
@author Joni
@since 04/12/2026
@param cMot, Character, codigo do motivo (F7G_SIGLA)
@return Logical, .T. se o motivo pode ser usado no lote
/*/
//-----------------------------------------------------------------------------
Static Function fMotElegivel(cMot)
Local aArea := FWGetArea()
Local lRet  := .T.

If !Empty(cMot) .And. fTemCpo("F7G", "F7G_XBXLOT")
	DbSelectArea("F7G")
	F7G->(DbSetOrder(1))
	If F7G->(MsSeek(xFilial("F7G") + cMot)) .And. F7G->F7G_XBXLOT <> "S"
		FWAlertWarning("Motivo de Baixa " + AllTrim(cMot) + " não habilitado para a Baixa em Massa/Lote CAOA " + ;
		               "(campo Baixa Lote do cadastro de motivos, F7G_XBXLOT).", "Atenção")
		lRet := .F.
	EndIf
EndIf

FWRestArea(aArea)
Return lRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fModCtb
Chamado 001041 (GAP227) - Modalidade contabil do lote:
1 = motivo nao movimenta banco + Gera Mov. = Sim (LP da baixa pela conta do Banco Emp; DH grava 2)
3 = motivo nao movimenta banco + Gera Mov. = Nao (baixa sem banco)
branco = motivo que movimenta banco (regra atual, LP pelo banco da propria baixa)
@author Joni
@since 04/12/2026
/*/
//-----------------------------------------------------------------------------
Static Function fModCtb()
Local cRet := ""

If cMovBcoM == "N"
	cRet := IIf(cGeraMov == "S", "1", "3")
EndIf

Return cRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fVldBcoEmp
Chamado 001041 (GAP227) - Valida o banco informado (SA6 posicionada) para a modalidade 1:
Banco Emp (A6_XBCOEM) preenchido e unico na filial da SA6, e conta contabil (A6_CONTA) valida.
Guarda o Banco Emp e a filial efetiva da SA6 para a gravacao na SE5 (PEs SE5FI070/SE5FI080).
@author Joni
@since 04/12/2026
@return Logical
/*/
//-----------------------------------------------------------------------------
Static Function fVldBcoEmp()
Local cBcoEmp := ""
Local cFilSA6 := SA6->A6_FILIAL
Local cDesBco := AllTrim(SA6->A6_COD) + "/" + AllTrim(SA6->A6_AGENCIA) + "/" + AllTrim(SA6->A6_NUMCON)
Local cAliasQ := ""
Local cQry    := ""
Local nQtd    := 0

If !fTemCpo("SA6", "A6_XBCOEM")
	FWAlertWarning("Campo Banco Emp (A6_XBCOEM) não encontrado no cadastro de bancos.", "Atenção")
	Return .F.
EndIf

cBcoEmp := SA6->A6_XBCOEM
If Empty(cBcoEmp)
	FWAlertWarning("O banco " + cDesBco + " está sem Banco Emp (A6_XBCOEM). Preencha o Banco Emp no cadastro de bancos " + ;
	               "para processar o lote com movimento bancário consolidado.", "Atenção")
	Return .F.
EndIf

cAliasQ := GetNextAlias()
cQry := "SELECT COUNT(*) QTD "
cQry += "  FROM " + RetSqlName("SA6") + " SA6 "
cQry += " WHERE SA6.A6_FILIAL  = '" + cFilSA6 + "' "
cQry += "   AND SA6.A6_XBCOEM  = '" + cBcoEmp + "' "
cQry += "   AND SA6.D_E_L_E_T_ = ' ' "
MPSysOpenQuery(cQry, cAliasQ)
nQtd := (cAliasQ)->QTD
(cAliasQ)->(DbCloseArea())

If nQtd > 1
	FWAlertWarning("O Banco Emp " + AllTrim(cBcoEmp) + " está informado em mais de um banco da filial " + AllTrim(cFilSA6) + ;
	               ". Ajuste o cadastro de bancos: o Banco Emp deve ser único por filial.", "Atenção")
	Return .F.
EndIf

If Empty(SA6->A6_CONTA)
	FWAlertWarning("O banco " + cDesBco + " (Banco Emp " + AllTrim(cBcoEmp) + ") está sem Conta Contábil (A6_CONTA).", "Atenção")
	Return .F.
EndIf

CT1->(DbSetOrder(1)) //CT1_FILIAL+CT1_CONTA
If !CT1->(MsSeek(xFilial("CT1") + SA6->A6_CONTA))
	FWAlertWarning("A Conta Contábil " + AllTrim(SA6->A6_CONTA) + " do banco " + cDesBco + " não está cadastrada no plano de contas.", "Atenção")
	Return .F.
EndIf
If CT1->CT1_BLOQ == "1" .Or. CT1->CT1_CLASSE <> "2"
	FWAlertWarning("A Conta Contábil " + AllTrim(SA6->A6_CONTA) + " do banco " + cDesBco + " está bloqueada ou não é analítica.", "Atenção")
	Return .F.
EndIf

_cF432Bco := cBcoEmp
_cF432Fil := cFilSA6

Return .T.

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fLoteSE5
Chamado 001041 - Grava E5_LOTE nos registros da SE5 da baixa (RA/NCC), pelos RECNOs guardados no PE
SE5FI070 (U_F432SE5). Sem RECNOs (PE fora do RPO), grava no registro posicionado, como antes.
@author Joni
@since 04/12/2026
/*/
//-----------------------------------------------------------------------------
Static Function fLoteSE5(cLote)
Local nX := 0

DbSelectArea("SE5")
If Len(_aF432Rec) > 0
	For nX := 1 To Len(_aF432Rec)
		SE5->(DbGoTo(_aF432Rec[nX]))
		RecLock("SE5", .F.)
			SE5->E5_LOTE := cLote
		SE5->(MsUnlock())
	Next nX
Else
	RecLock("SE5", .F.)
		SE5->E5_LOTE := cLote
	SE5->(MsUnlock())
EndIf

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F432SE5
Chamado 001041 (GAP227) - Chamada pelos PEs SE5FI070 (titulo a receber) e FA070ADTSE5 (RA e NCC), da FINA070,
com a SE5 da baixa posicionada e antes
do lancamento contabil: guarda o RECNO e grava a referencia bancaria da Baixa em Massa/Lote CAOA
(E5_XBCOEM, E5_XBXFIL, E5_XBXCTB), lida pelo LP 520.
Fora da Baixa em Massa/Lote CAOA nao faz nada.
@author Joni
@since 04/12/2026
/*/
//-----------------------------------------------------------------------------
User Function F432SE5()

If !FwIsInCallStack("U_F0143201") .Or. Type("_aF432Rec") <> "A" .Or. SE5->(Eof())
	Return
EndIf

aAdd(_aF432Rec, SE5->(Recno()))

If !Empty(_cF432Ctb) .And. SE5->(FieldPos("E5_XBXCTB")) > 0
	RecLock("SE5", .F.)
		SE5->E5_XBXCTB := _cF432Ctb
		SE5->E5_XBCOEM := _cF432Bco
		SE5->E5_XBXFIL := _cF432Fil
	SE5->(MsUnlock())
	fRefFK5()
EndIf

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fRefFK5
Chamado 001041 (GAP227) - Grava a referencia bancaria do lote tambem na FK5 da baixa posicionada na SE5, quando o
padrao gerou FK5 (baixa do RA: E5_TIPODOC = VL). Localiza pelo processo financeiro (FKA). Baixa sem FK5: nao cria.
@author Joni
@since 08/12/2026
/*/
//-----------------------------------------------------------------------------
Static Function fRefFK5()
Local aArea   := {FKA->(FWGetArea()), FK5->(FWGetArea()), FWGetArea()}
Local cFilFKA := xFilial("FKA")
Local cIdProc := ""

If SE5->E5_TIPODOC == "VL" .And. SE5->E5_TABORI == "FK1" .And. FK5->(FieldPos("FK5_XBXCTB")) > 0
	FKA->(DbSetOrder(3)) //FKA_FILIAL+FKA_TABORI+FKA_IDORIG
	If FKA->(MsSeek(cFilFKA + "FK1" + SE5->E5_IDORIG))
		cIdProc := FKA->FKA_IDPROC
		FK5->(DbSetOrder(1)) //FK5_FILIAL+FK5_IDMOV
		FKA->(DbSetOrder(2)) //FKA_FILIAL+FKA_IDPROC+FKA_IDORIG+FKA_TABORI
		FKA->(MsSeek(cFilFKA + cIdProc))
		While FKA->(!Eof()) .And. FKA->FKA_FILIAL == cFilFKA .And. FKA->FKA_IDPROC == cIdProc
			If FKA->FKA_TABORI == "FK5" .And. FK5->(MsSeek(xFilial("FK5") + FKA->FKA_IDORIG))
				RecLock("FK5", .F.)
					FK5->FK5_XBXCTB := _cF432Ctb
					FK5->FK5_XBCOEM := _cF432Bco
					FK5->FK5_XBXFIL := _cF432Fil
				FK5->(MsUnlock())
			EndIf
			FKA->(DbSkip())
		EndDo
	EndIf
EndIf

aEval(aArea, {|x| FWRestArea(x)})
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F432E5C
Chamado 001041 (GAP227) - Chamada pelo PE SE5FI080 (FINA080): devolve os campos da referencia bancaria
da Baixa em Massa/Lote CAOA para acrescentar ao cCamposE5 (gravados na SE5 antes do lancamento contabil).
Fora da Baixa em Massa/Lote CAOA devolve vazio.
@author Joni
@since 04/12/2026
@return Character, trecho no formato do cCamposE5 (",{'E5_CAMPO','valor'}...")
/*/
//-----------------------------------------------------------------------------
User Function F432E5C()
Local cRet := ""

If FwIsInCallStack("U_F0143201") .And. Type("_cF432Ctb") == "C" .And. !Empty(_cF432Ctb) .And. SE5->(FieldPos("E5_XBXCTB")) > 0
	cRet += ",{'E5_XBXCTB' , '" + _cF432Ctb + "' }"
	cRet += ",{'E5_XBCOEM' , '" + _cF432Bco + "' }"
	cRet += ",{'E5_XBXFIL' , '" + _cF432Fil + "' }"
EndIf

Return cRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F432BUSO
Chamado 001041 (GAP227) - Indica se o Banco Emp da filial ja foi usado em movimentos da Baixa em Massa/Lote
CAOA (E5_XBXFIL + E5_XBCOEM). Usada pelos PEs do cadastro de bancos (MAT070OK, M070VLUS, M070VEXC).
Antes do UPD (sem E5_XBCOEM) devolve .F.
@author Joni
@since 04/12/2026
@return Logical
/*/
//-----------------------------------------------------------------------------
User Function F432BUSO(cFilSA6, cBcoEmp)
Local cAliasQ := ""
Local cQry    := ""
Local lRet    := .F.

If Empty(cBcoEmp) .Or. SE5->(FieldPos("E5_XBCOEM")) == 0
	Return .F.
EndIf

cAliasQ := GetNextAlias()
cQry := "SELECT COUNT(*) QTD "
cQry += "  FROM " + RetSqlName("SE5")
cQry += " WHERE E5_XBXFIL  = '" + cFilSA6 + "' "
cQry += "   AND E5_XBCOEM  = '" + cBcoEmp + "' "
cQry += "   AND D_E_L_E_T_ = ' ' "
MPSysOpenQuery(cQry, cAliasQ)
lRet := (cAliasQ)->QTD > 0
(cAliasQ)->(DbCloseArea())

Return lRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F432BDEL
Chamado 001041 (GAP227) - Exclusao do banco posicionado (SA6): recusada quando o Banco Emp ja foi usado
em movimentos da Baixa em Massa/Lote CAOA. Chamada pelos PEs M070VLUS (MVC) e M070VEXC.
@author Joni
@since 04/12/2026
@param cPE, Character, nome do PE (para o Help)
@return Logical, .T. permite excluir
/*/
//-----------------------------------------------------------------------------
User Function F432BDEL(cPE)

If SA6->(Eof()) .Or. SA6->(FieldPos("A6_XBCOEM")) == 0 .Or. Empty(SA6->A6_XBCOEM)
	Return .T.
EndIf

If U_F432BUSO(SA6->A6_FILIAL, SA6->A6_XBCOEM)
	Help(,,cPE,,"O banco " + AllTrim(SA6->A6_COD) + "/" + AllTrim(SA6->A6_AGENCIA) + "/" + AllTrim(SA6->A6_NUMCON) + ;
	     " (Banco Emp " + AllTrim(SA6->A6_XBCOEM) + ") já foi usado em baixas da Baixa em Massa/Lote CAOA e não pode ser excluído.",1,0,,,,,, ;
	     {"Bloqueie o banco em vez de excluí-lo."})
	Return .F.
EndIf

Return .T.

