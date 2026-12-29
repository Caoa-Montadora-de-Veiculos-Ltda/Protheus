#Include "Totvs.ch"
#Include "PRTopDef.ch"
#Include "FWMVCDef.ch"

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F0171501
Programa desenvolvido para realizar baixa em massa 
no Contas a Receber.
@type function
@author Edson Bella - TOTVS
@since 12/05/2026
@history Edson Bella - TOTVS- 12/11/2026 - MIT031 (GAP017) - Cancelamento em transacao unica (rollback
total em caso de erro), bloqueio de lote com movimento conciliado, estorno do movimento consolidado
FINA100 uma unica vez (independente da data de baixa/credito), sem atingir os movimentos das baixas
individuais, e correcao da sequencia de baixa no cancelamento de NCC/RA.
@history 04/12/2026; Joni; Chamado 001041 - MIT031 GAP227 (ID047) - Canc. Baixa em Massa/Lote CAOA: cancela no
titulo a receber a baixa DO LOTE (AUTSEQ = E5_SEQ da baixa com historico "BX LOTE: " + lote), e nao a primeira
baixa do titulo; antes de cancelar, confere se a conta contabil do Banco Emp (A6_CONTA) ainda e a usada na
contabilizacao das baixas do lote (modalidade 1), para o estorno sair na mesma conta; textos renomeados.
@history 08/12/2026; Joni; Chamado 001041 - RA, NCC e titulo a pagar usados em mais de um lote: o lote traz e cancela a
baixa DELE, localizada na SE5. Antes valia so o ultimo lote gravado no titulo (E1_LOTE/E2_LOTE): o RA/NCC/CP do lote
anterior ficava fora do cancelamento e, no contas a pagar, a FINA080 cancelava a primeira baixa do titulo.
@history 09/12/2026; Joni; Chamado 001058 - MIT031 GAP017 (cenario 583): a trava de conciliacao olhava so o E5_RECONC dos
movimentos com E5_LOTE = lote. A conciliacao feita pelo Gesplan marca a FK5 (FK5_DTCONC) e o consolidado da FINA100 passou
sem bloqueio. Agora, antes de qualquer cancelamento, varre todos os movimentos do lote (consolidado e baixas individuais)
e recusa o lote inteiro se algum estiver conciliado na SE5 (E5_RECONC) ou na FK5 (FK5_DTCONC, pela FKA do movimento).
@history 22/12/2026; Joni; Chamado 001091 - MIT031 GAP017 (cenario 583): o cancelamento ficava parado antes da janela
"Processando". As duas conferencias previas (conciliacao e conta do Banco Emp) liam a SE5, a FK5/FKA e a CV3/CT2 sem chave
de indice. Passam a partir dos movimentos do lote (filial + lote e filial + data da baixa) e a buscar FKA/FK5, CV3 e CT2
pela chave. As regras de bloqueio sao as mesmas. Tambem: titulo com Razao Especial F baixado pelo lote - a NCC com Razao
Especial A gerada na baixa e excluida junto (FA070CAN); se ela ja foi usada, o lote inteiro e recusado antes de comecar.
@version 4.2
/*/
//-----------------------------------------------------------------------------
User Function F0171501()
//--- Declaração de Variáveis ---
Local aArea    As Array
Local aBkpARot As Array

Private cMarca    As Character

Private cPastaErro 		:= "C:\TOTVS_LOG\"
Private cNomeErro  		:= "baixaCR_" + dToS(Date()) + "_" + StrTran(Time(), ":", "-") + ".txt"
Private cTextoErro      := ""

Private aRet     As Array

Private lMsErroAuto 	:= .F.
Private lAutoErrNoFile  := .T.
Private lMsHelpAuto 	:= .T.
Private lErroCanc       := .F. //MIT031 - Indica erro em qualquer etapa do cancelamento do lote
Private _cF715Lot       := ""  //Chamado 001091 - lote em cancelamento (lido pelo PE FA070CAN)
Private _cF715NCC       := ""  //Chamado 001091 - erro na exclusao da NCC da Razao Especial F (gravado pelo PE FA070CAN)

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

//Função para obter os parâmetros da tela de parâmetros
Static Function xGetParams(aRet, _cEdit)
Local lRet     As Logical
Local aPergs   As Array
Local xPar2    As Date
Local xPar3    As Character

//--- Inicialização de Variáveis ---
lRet   := .F.
aPergs := {}
aRet   := {}

xPar1    := Ctod(Space(8))
xPar2    := Space(4)
xPar3    := Space(100)

//Adicionando os parametros do ParamBox
aAdd(aPergs, {1,"Data da Baixa"     , xPar1, "", ".T.", "", _cEdit, 80, .T.})
aAdd(aPergs, {1,"Lote"           	, xPar2, "", ".T.", "", _cEdit, 50, .T.})
aAdd(aPergs, {1,"Historico"         , xPar3, "", ".T.", "", _cEdit, 110, .F.})

lRet := ParamBox(aPergs, "Canc. Baixa em Massa/Lote CAOA - Informe os parâmetros", @aRet , , , .T. /*lCentered*/, 0, 0, , , .T. /*lCanSave*/, .T. /*lUserSave*/)

Return lRet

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

Private    cFontUti   := "Tahoma"
Private    oFontSubN  := TFont():New(cFontUti,,-12,,.T.)

Private oPanelUp
Private oPanelMid
Private oPanelDown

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

DEFINE MSDIALOG oDlgMark TITLE 'Canc. Baixa em Massa/Lote CAOA - Títulos do Lote' FROM 000, 000  TO nJanAltu, nJanLarg COLORS 0, 16777215 PIXEL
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

oTButton1 := TButton():New( 005, 005, "Processa Canc. Baixas",oPanelUp,{|| u_F715AUX1()}, 60,10,,,.F.,.T.,.F.,,.F.,,,.F. )

oFolder := TFolder():New(0,0,aFolders,,oPanelMid,,,,.T.,,(nJanLarg/2)-1,(nJanAltu*0.80/2)-15)

Processa({|| fPopula(.F.)}, 'Processando...')

Processa({|| xSelRANCC()}, 'Selecionando NCCs e RA...') 

Processa({|| xSelCP()}, 'Selecionando Contas a Pagar...') 

aColunas := fCriaCols("CR")
aColRA   := fCriaCols("RA")
aColCP   := fCriaCols("CP")

oMarkBrowse:DisableFilter()
oMarkBrowse:DisableConfig()
oMarkBrowse:DisableSeek()
oMarkBrowse:DisableSaveConfig()
oMarkBrowse:SetFontBrowse(oFontGrid)
oMarkBrowse:SetTemporary(.T.)
oMarkBrowse:SetColumns(aColunas)

oMarkBrowse:SetOwner(oFolder:aDialogs[1])

oMarkRA:DisableFilter()
oMarkRA:DisableConfig()
oMarkRA:DisableSeek()
oMarkRA:DisableSaveConfig()
oMarkRA:SetFontBrowse(oFontGrid)
oMarkRA:SetTemporary(.T.)
oMarkRA:SetColumns(aColRA)

oMarkRA:SetOwner(oFolder:aDialogs[2])

oMarkCP:DisableFilter()
oMarkCP:DisableConfig()
oMarkCP:DisableSeek()
oMarkCP:DisableSaveConfig()
oMarkCP:SetFontBrowse(oFontGrid)
oMarkCP:SetTemporary(.T.)
oMarkCP:SetColumns(aColCP)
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

ADD OPTION aRotina TITLE 'Bx em Lote'  ACTION 'u_F432AUX1'     OPERATION 2 ACCESS 0
ADD OPTION aRotina TITLE 'Sel RA/NCC'  ACTION 'Eval(bSelNCC)'     OPERATION 2 ACCESS 0
ADD OPTION aRotina TITLE 'Sel CP'      ACTION 'Eval(bSelCP)'     OPERATION 2 ACCESS 0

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
Static Function fPopula(_lLimpa)
//--- Declaração de Variáveis ---
Local cQryDados As Character
Local nTotal    As Number
Local nAtual    As Number
Local _cTitCo   As Character

//--- Inicialização de Variáveis ---
cQryDados := ''
nTotal    := 0
nAtual    := 0
_cTitCo   := ""

If _lLimpa
	IF !xGetParams(@aRet, ".T.")
		Return
	ENDIF
	(cAliasTmp)->(AvZap())
End

cQryDados += "SELECT DISTINCT"+ CRLF
cQryDados += "  SE1.E1_FILORIG AS FILORIG, SE1.E1_FILIAL AS XEMP, SE1.E1_XDIVIS AS XDIVIS, SE1.E1_PREFIXO AS PREFIXO, SE1.E1_NUM AS NUMERO, SE1.E1_TIPO AS TIPO,  SE1.E1_CLIENTE AS CLIENTE, "+ CRLF
cQryDados += "  SE1.E1_LOJA AS LOJA, SE1.E1_SALDO AS SALDO, SE1.E1_BAIXA AS BAIXA, SE1.E1_VALOR AS VALOR, SE1.R_E_C_N_O_ RECSE1, SE1.E1_PARCELA AS PARCELA, E1_NUM||E1_TIPO ||E1_LOJA AS DOCUMENTO,"+ CRLF
cQryDados += "  SE1.E1_NOMCLI, SE1.E1_XNUMATR, SE1.E1_XREFER, SE1.E1_XTPSAP, SE1.E1_EMISSAO AS EMISSAO " + CRLF // CAMPOS NOVOS
cQryDados += "FROM "+RetSqlName("SE1")+" SE1 "+ CRLF
cQryDados += "WHERE "+ CRLF
cQryDados += " SE1.E1_TIPO NOT IN ('NCC','RA','PR') "+ CRLF
cQryDados += " AND SE1.D_E_L_E_T_ = ' ' "+ CRLF
cQryDados += " AND SE1.E1_BAIXA = '"+DTOS(MV_PAR01)+"' "+ CRLF

IF !Empty(MV_PAR02)
	cQryDados += " AND E1_LOTE = '" + MV_PAR02 + "' " + CRLF
EndIf

dbUseArea(.T.,"TOPCONN",TcGenQry(,,ChangeQuery(cQryDados)),'QRYDADTMP',.F.,.T.)

DbSelectArea('QRYDADTMP')
Count to nTotal
ProcRegua(nTotal)
QRYDADTMP->(DbGoTop())

While !QRYDADTMP->(EoF())
	nAtual++
	IncProc('Analisando registro ' + cValToChar(nAtual) + ' de ' + cValToChar(nTotal) + '...')

	_cTitCo := aLLTRIM(QRYDADTMP->PREFIXO+QRYDADTMP->NUMERO+QRYDADTMP->PARCELA+QRYDADTMP->TIPO+QRYDADTMP->LOJA)

	RecLock(cAliasTmp, .T.)
	(cAliasTmp)->OK          := cMarcaZ0
	(cAliasTmp)->E1_FILORIG  := QRYDADTMP->FILORIG
	(cAliasTmp)->E1_FILIAL   := QRYDADTMP->XEMP
	(cAliasTmp)->E1_XDIVIS   := QRYDADTMP->XDIVIS
	(cAliasTmp)->REGCON      := _cTitCo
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
	(cAliasTmp)->E1_BAIXA    := Stod(QRYDADTMP->BAIXA)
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
	aAdd(aEstrut, { 'REGCON'    , 'Reg.Compens.', 'C', 20, 0, ''})
	aAdd(aEstrut, { 'E1_PREFIXO', 'Prefixo'     , 'C', GetSx3Cache("E1_PREFIXO","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_NUM'    , 'Numero'      , 'C', GetSx3Cache("E1_NUM"    ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_TIPO'   , 'Tipo'        , 'C', GetSx3Cache("E1_TIPO"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_PARCELA', 'Parcela'     , 'C', GetSx3Cache("E1_PARCELA","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_CLIENTE', 'Cod. Cliente', 'C', GetSx3Cache("E1_CLIENTE","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_LOJA'   , 'Loja'        , 'C', GetSx3Cache("E1_LOJA"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XNOME'  , 'Nome Cliente', 'C', GetSx3Cache("A1_NOME"  ,"X3_TAMANHO") , 0, ''})
	aAdd(aEstrut, { 'E1_EMISSAO', 'Emissao'     , 'D', GetSx3Cache("E1_EMISSAO","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_VALOR'  , 'Valor'       , 'N', GetSx3Cache("E1_VALOR"  ,"X3_TAMANHO"), 2, '@E 9,999,999,999.99'})
	aAdd(aEstrut, { 'E1_SALDO'  , 'Saldo'       , 'N', GetSx3Cache("E1_SALDO"  ,"X3_TAMANHO"), 2, '@E 9,999,999,999.99'})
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
	aAdd(aEstrut, { 'REGCON'    , 'Reg.Compens.', 'C', 20, 0, ''})
	aAdd(aEstrut, { 'E1_PREFIXO', 'Prefixo'     , 'C', GetSx3Cache("E1_PREFIXO","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_NUM'    , 'Numero'      , 'C', GetSx3Cache("E1_NUM"    ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_TIPO'   , 'Tipo'        , 'C', GetSx3Cache("E1_TIPO"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_PARCELA', 'Parcela'     , 'C', GetSx3Cache("E1_PARCELA","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_CLIENTE', 'Cod. Cliente', 'C', GetSx3Cache("E1_CLIENTE","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_LOJA'   , 'Loja'        , 'C', GetSx3Cache("E1_LOJA"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XNOME'  , 'Nome Cliente', 'C', GetSx3Cache("A1_NOME"  ,"X3_TAMANHO") , 0, ''})
	aAdd(aEstrut, { 'E1_EMISSAO', 'Emissao'     , 'D', GetSx3Cache("E1_EMISSAO","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_VALOR'  , 'Valor'       , 'N', GetSx3Cache("E1_VALOR"  ,"X3_TAMANHO"), 2, '@E 999,999,999.99'})
	aAdd(aEstrut, { 'E1_SALDO'  , 'Saldo'       , 'N', GetSx3Cache("E1_SALDO"  ,"X3_TAMANHO"), 2, '@E 999,999,999.99'})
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
	aAdd(aEstrut, { 'REGCON'    , 'Reg.Compens.', 'C', 20, 0, ''})
	aAdd(aEstrut, { 'E2_PREFIXO', 'Prefixo'     , 'C', GetSx3Cache("E2_PREFIXO","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E2_NUM'    , 'Numero'      , 'C', GetSx3Cache("E2_NUM"    ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E2_TIPO'   , 'Tipo'        , 'C', GetSx3Cache("E2_TIPO"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E2_PARCELA', 'Parcela'     , 'C', GetSx3Cache("E2_PARCELA","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E2_FORNECE', 'Cod. Fornecedor', 'C', GetSx3Cache("E2_FORNECE","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E2_LOJA'   , 'Loja'        , 'C', GetSx3Cache("E2_LOJA"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E2_NOMFOR'  , 'Nome Fornecedor', 'C', GetSx3Cache("A2_NOME"  ,"X3_TAMANHO") , 0, ''})
	aAdd(aEstrut, { 'E2_EMISSAO', 'Emissao'     , 'D', GetSx3Cache("E2_EMISSAO","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E2_VALOR'  , 'Valor'       , 'N', GetSx3Cache("E2_VALOR"  ,"X3_TAMANHO"), 2, '@E 9,999,999,999.99'})
	aAdd(aEstrut, { 'E2_SALDO'  , 'Saldo'       , 'N', GetSx3Cache("E2_SALDO"  ,"X3_TAMANHO"), 2, '@E 9,999,999,999.99'})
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
/*/{Protheus.doc} F715AUX1
Ponto de entrada para o botão 'Canc. Baixa em Massa/Lote CAOA' do menu, que dispara o processamento
dos títulos marcados no browse.
@author Edson Bella - TOTVS
@since 04/12/2025
/*/
//-----------------------------------------------------------------------------
User Function F715AUX1()
Local dBaixa := MV_PAR01 //Chamado 001091 - guardados aqui: a FINA070/FINA100 trocam os MV_PAR
Local cLote  := MV_PAR02

//Chamado 001091 - sem titulo na grade (data da baixa diferente da do lote) so o consolidado seria estornado
If !fGradeOk(cLote)
	Return
EndIf

//MIT031 - Restricao de conciliacao: verifica ANTES de cancelar qualquer titulo
If !fVldConc(cLote, dBaixa)
	Return
EndIf

//Chamado 001041 (GAP227) - conta do Banco Emp alterada depois da contabilizacao: recusa o cancelamento
If !fVldCtaBco(cLote, dBaixa)
	Return
EndIf

//Chamado 001091 - NCC (Razao Especial A) gerada pelo lote e ja utilizada: recusa o cancelamento
If !fVldNCC(cLote)
	Return
EndIf

lErroCanc := .F.
_cF715Lot := AllTrim(cLote)
_cF715NCC := ""

//MIT031 - Cancelamento em transacao unica: qualquer erro desfaz todo o lote
Begin Transaction
	Processa({|| fProcessa()}, 'Processando...')
	If lErroCanc
		DisarmTransaction()
	EndIf
End Transaction

If lErroCanc
	cTextoErro += "*** ROLLBACK EFETUADO: nenhum cancelamento do lote " + AllTrim(cLote) + " foi mantido. ***" + CRLF
EndIf

MemoWrite(cPastaErro + cNomeErro, cTextoErro)
ShellExecute("OPEN", cNomeErro, "", cPastaErro, 1)

If lErroCanc
	FWAlertError("Houve erro no cancelamento do lote " + AllTrim(cLote) + ". Todas as operações foram desfeitas. Verifique o log.", "Erro no cancelamento")
Else
	MsgInfo("Cancelamento do lote " + AllTrim(cLote) + " concluído.", "Canc. Baixa em Massa/Lote CAOA")
EndIf

oDlgMark:End()

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fVldConc
MIT031 - Bloqueia o cancelamento do lote inteiro quando algum movimento bancario dele estiver conciliado.
Roda ANTES de qualquer cancelamento (F715AUX1). Chamado 001058: alem do E5_RECONC, olha a FK5_DTCONC.
@author Edson Bella - TOTVS
@since 12/11/2026
/*/
//-----------------------------------------------------------------------------
Static Function fVldConc(cLote, dBaixa)
Local cMsg := ""

fEspera({|| cMsg := U_F715CONC(cLote, dBaixa)}, "Conferindo a conciliação bancária do lote...")

If !Empty(cMsg)
	FWAlertWarning(cMsg, "Atenção")
	Return .F.
EndIf

Return .T.

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F715CONC
Chamado 001058 (GAP017, cenario 583) - Confere se o lote tem movimento bancario conciliado.
Varre TODOS os movimentos do lote na SE5: o consolidado da FINA100 (E5_LOTE = lote) e as baixas individuais
(historico "BX LOTE: " + lote). Conciliado = E5_RECONC preenchido na SE5 OU FK5_DTCONC preenchida na FK5 do
movimento (a conciliacao pelo Gesplan marca so a FK5). A FK5 vem pela FKA: movimento de origem FK5 pelo
E5_IDORIG = FK5_IDMOV; baixa (FK1/FK2) pela FKA do mesmo processo (FKA_IDPROC) com origem FK5.
Movimento cancelado/estornado (E5_SITUACA C, E ou X) e registro de estorno (E5_TIPODOC ES) nao contam.
Chamado 001091 - parte dos movimentos do lote pelos indices da SE5 (filial + lote e filial + data da baixa; todas as
baixas do lote tem a mesma data) e busca a FKA e a FK5 pela chave de cada movimento (fMovConc). Antes a consulta nao
usava indice (causa provavel da tela parada).
@param cLote, Character, numero do lote
@param dBaixa, Date, data da baixa do lote (sem ela, as baixas sao procuradas so pelo historico, mais lento)
@return Character, vazio se o lote esta livre; texto da mensagem ao usuario se ha movimento conciliado
@author Joni
@since 09/12/2026
/*/
//-----------------------------------------------------------------------------
User Function F715CONC(cLote, dBaixa)
Local cAliasQ := GetNextAlias()
Local cQry    := ""
Local cCampos := ""
Local cFiltro := ""
Local cLoteTr := AllTrim(cLote)
Local cMsg    := ""
Local cLista  := ""
Local nQtd    := 0
Local lFK5    := AliasInDic("FK5") .And. AliasInDic("FKA")
Local aArea   := FWGetArea()

Default dBaixa := CToD("")

If Empty(cLoteTr)
	Return ""
EndIf

cCampos := "SELECT SE5.R_E_C_N_O_ RECSE5, SE5.E5_FILIAL, SE5.E5_DATA, SE5.E5_PREFIXO, SE5.E5_NUMERO, SE5.E5_VALOR, "
cCampos += "       SE5.E5_RECONC, SE5.E5_TABORI, SE5.E5_IDORIG "
cCampos += "  FROM " + RetSqlName("SE5") + " SE5 "
cCampos += " WHERE SE5.E5_FILIAL IN (" + fFilTab("SE5") + ") "

cFiltro := "   AND SE5.E5_SITUACA NOT IN ('C','E','X') "
cFiltro += "   AND SE5.E5_TIPODOC <> 'ES' "
cFiltro += "   AND SE5.D_E_L_E_T_ = ' ' "

//Consolidado da FINA100 e baixas com o lote gravado: indice 5 da SE5 (filial + lote)
cQry := cCampos + "   AND SE5.E5_LOTE = '" + PadR(cLoteTr, TamSX3("E5_LOTE")[1]) + "' " + cFiltro
cQry += " UNION "
//Baixas individuais: indice 1 da SE5 (filial + data) e o historico da rotina
cQry += cCampos
If !Empty(dBaixa)
	cQry += "   AND SE5.E5_DATA = '" + DToS(dBaixa) + "' "
EndIf
cQry += "   AND RTRIM(SE5.E5_HISTOR) = 'BX LOTE: " + cLoteTr + "' " + cFiltro
cQry += " ORDER BY 1 "

If lFK5
	DbSelectArea("FKA")
	DbSelectArea("FK5")
EndIf

MPSysOpenQuery(cQry, cAliasQ)
While !(cAliasQ)->(EoF())
	If !Empty((cAliasQ)->E5_RECONC) .Or. (lFK5 .And. fMovConc((cAliasQ)->E5_FILIAL, (cAliasQ)->E5_TABORI, (cAliasQ)->E5_IDORIG))
		nQtd++
		If nQtd <= 5
			cLista += CRLF + "- " + DToC(SToD((cAliasQ)->E5_DATA)) + " | " + IIf(Empty((cAliasQ)->E5_NUMERO), "movimento bancário do lote (FINA100)", ;
			          "título " + AllTrim((cAliasQ)->E5_PREFIXO) + "/" + AllTrim((cAliasQ)->E5_NUMERO)) + ;
			          " | " + AllTrim(Transform((cAliasQ)->E5_VALOR, "@E 999,999,999.99"))
		EndIf
	EndIf
	(cAliasQ)->(DbSkip())
EndDo
(cAliasQ)->(DbCloseArea())

If nQtd > 0
	cMsg := "O lote " + cLoteTr + " possui " + cValToChar(nQtd) + " movimento(s) bancário(s) conciliado(s) (consolidado gerado pela " + ;
	        "FINA100 e/ou baixas do lote), e por isso o cancelamento do lote inteiro foi impedido. Nenhum título ou movimento foi cancelado. " + ;
	        "Desfaça a conciliação bancária (Gesplan ou conciliação do Protheus) e cancele o lote novamente." + cLista
	If nQtd > 5
		cMsg += CRLF + "... e mais " + cValToChar(nQtd - 5) + "."
	EndIf
EndIf

FWRestArea(aArea)

Return cMsg

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fMovConc
Chamado 001091 - Confere pela chave se o movimento da SE5 esta conciliado na FK5 (FK5_DTCONC): a FK5 do proprio movimento
(E5_IDORIG = FK5_IDMOV) ou as FK5 do mesmo processo financeiro (FKA). Mesma regra do chamado 001058.
@author Joni
@since 22/12/2026
/*/
//-----------------------------------------------------------------------------
Static Function fMovConc(cFilMov, cTabOri, cIdOrig)
Local aArea   := {FKA->(FWGetArea()), FK5->(FWGetArea()), FWGetArea()}
Local aProc   := {}
Local nX      := 0
Local lRet    := .F.

If !Empty(cIdOrig)
	FK5->(DbSetOrder(1)) //FK5_FILIAL+FK5_IDMOV
	lRet := FK5->(DbSeek(cFilMov + cIdOrig)) .And. !Empty(FK5->FK5_DTCONC)

	If !lRet
		FKA->(DbSetOrder(3)) //FKA_FILIAL+FKA_TABORI+FKA_IDORIG
		FKA->(DbSeek(cFilMov + cTabOri + cIdOrig))
		While FKA->(!Eof()) .And. FKA->(FKA_FILIAL+FKA_TABORI+FKA_IDORIG) == cFilMov + cTabOri + cIdOrig
			aAdd(aProc, FKA->FKA_IDPROC)
			FKA->(DbSkip())
		EndDo

		FKA->(DbSetOrder(2)) //FKA_FILIAL+FKA_IDPROC+FKA_IDORIG+FKA_TABORI
		For nX := 1 To Len(aProc)
			FKA->(DbSeek(cFilMov + aProc[nX]))
			While !lRet .And. FKA->(!Eof()) .And. FKA->(FKA_FILIAL+FKA_IDPROC) == cFilMov + aProc[nX]
				If FKA->FKA_TABORI == "FK5"
					lRet := FK5->(DbSeek(cFilMov + FKA->FKA_IDORIG)) .And. !Empty(FK5->FK5_DTCONC)
				EndIf
				FKA->(DbSkip())
			EndDo
		Next nX
	EndIf
EndIf

aEval(aArea, {|x| FWRestArea(x)})
Return lRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fFilTab
Chamado 001091 - Filiais da tabela no grupo de empresas, no formato do IN do SQL, para a consulta usar o indice (todos
comecam pela filial) sem deixar de olhar o grupo inteiro.
@author Joni
@since 22/12/2026
/*/
//-----------------------------------------------------------------------------
Static Function fFilTab(cTab)
Local aSM0 := FWLoadSM0()
Local cFil := xFilial(cTab)
Local cRet := "'" + cFil + "'"
Local nX   := 0

For nX := 1 To Len(aSM0)
	If aSM0[nX][1] == cEmpAnt
		cFil := xFilial(cTab, aSM0[nX][2])
		If !("'" + cFil + "'" $ cRet)
			cRet += ",'" + cFil + "'"
		EndIf
	EndIf
Next nX

Return cRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fEspera
Chamado 001091 - Executa a conferencia mostrando ao usuario o que esta sendo feito.
@author Joni
@since 22/12/2026
/*/
//-----------------------------------------------------------------------------
Static Function fEspera(bAcao, cTexto)

If IsBlind()
	Eval(bAcao)
Else
	FWMsgRun(, bAcao, "Aguarde", cTexto)
EndIf

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fGradeOk
Chamado 001091 - Recusa o cancelamento quando nenhuma das tres abas tem titulo: nesse caso so o movimento consolidado
seria estornado e as baixas ficariam (lote cancelado pela metade).
@author Joni
@since 22/12/2026
/*/
//-----------------------------------------------------------------------------
Static Function fGradeOk(cLote)
Local aAls := {cAliasTmp, cAliasRA, cAliasCP}
Local nX   := 0
Local lTem := .F.

For nX := 1 To Len(aAls)
	(aAls[nX])->(DbGoTop())
	lTem := lTem .Or. !(aAls[nX])->(EoF())
Next nX

If !lTem
	FWAlertWarning("Nenhum título do lote " + AllTrim(cLote) + " foi encontrado para a data da baixa informada. Nada foi cancelado. " + ;
	               "Confira a Data da Baixa e o Lote.", "Atenção")
EndIf

Return lTem

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fVldNCC
Chamado 001091 - Titulo com Razao Especial F baixado pelo lote gera uma NCC com Razao Especial A (PE FINM010, historico
"BX LOTE: " + lote). O cancelamento exclui essa NCC. Se ela ja foi usada (saldo diferente do valor), o lote inteiro e
recusado ANTES de comecar. NCC sem historico (lote baixado antes deste chamado) e conferida no PE FA070CAN, que sabe se o
titulo foi reaberto por inteiro; se ja foi usada, o lote e desfeito e o motivo vai para o log.
@author Joni
@since 22/12/2026
/*/
//-----------------------------------------------------------------------------
Static Function fVldNCC(cLote)
Local aArea  := {SE1->(FWGetArea()), FWGetArea()}
Local cChave := ""
Local cCli   := ""
Local cLista := ""

SE1->(DbSetOrder(1)) //E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO
(cAliasTmp)->(DbGoTop())
While !(cAliasTmp)->(EoF())
	SE1->(DbGoTo((cAliasTmp)->RECSE1))
	If AllTrim(SE1->E1_XCODRAZ) == "F"
		cCli   := SE1->(E1_CLIENTE+E1_LOJA)
		cChave := SE1->(E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA) + PadR("NCC", TamSX3("E1_TIPO")[1])
		SE1->(DbSeek(cChave))
		While SE1->(!Eof()) .And. SE1->(E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO) == cChave
			If SE1->(E1_CLIENTE+E1_LOJA) == cCli .And. AllTrim(SE1->E1_XCODRAZ) == "A" .And. ;
			   AllTrim(SE1->E1_HIST) == "BX LOTE: " + AllTrim(cLote) .And. SE1->E1_SALDO <> SE1->E1_VALOR
				cLista += CRLF + "- NCC " + AllTrim(SE1->E1_PREFIXO) + "/" + AllTrim(SE1->E1_NUM) + " parcela " + AllTrim(SE1->E1_PARCELA)
			EndIf
			SE1->(DbSkip())
		EndDo
	EndIf
	(cAliasTmp)->(DbSkip())
EndDo
(cAliasTmp)->(DbGoTop())

aEval(aArea, {|x| FWRestArea(x)})

If !Empty(cLista)
	FWAlertWarning("Não é possível cancelar o lote " + AllTrim(cLote) + ": a NCC com Razão Especial A gerada pela baixa já foi utilizada. " + ;
	               "Nenhum título ou movimento foi cancelado. Desfaça a utilização da NCC e cancele o lote novamente." + cLista, "Atenção")
EndIf

Return Empty(cLista)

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
Local nAux      As Number
Local aTitBx    As Array
Local aLogErro  As Array
Local _cFilOri  As Character
Local aFINA100  As Array
Local nSaldoE1  As Number
Local cHistor   As Character
Local cNaturez  As Character
Local cMotBx    As Character
Local aGDData	:= {}
Local cSeqLote  := "" //Chamado 001041
Local nOpBxCP   := 0  //Chamado 001041

//MIT031 - Data da Baixa (MV_PAR01) nao e mais usada no filtro do consolidado (gravado na Data Credito)
Local cMV_PAR02	:= MV_PAR02
Local cMV_PAR03	:= MV_PAR03

Private aBaixaSE5 := {}

//--- Variáveis utilizados para controle da geração do movimento bancário ---
aFINA100  := {}
nSaldoE1  := 0
cHistor   := "" 
cNaturez  := SuperGetMV("ES_NATUCR",.F.,"") //Motivo de Baixa Padrão	
cMotBx    := "" //MIT031 - ES_MOTBXCR nao e mais utilizado (cancelamento usa "CANC. EM MASSA")

//--- Inicialização de Variáveis ---
aArea    := FWGetArea()
nAtual   := 0
nTotal   := 0
nTotMarc := 0
aBaixa   := {}
aTitulo  := {}
_nRecSE5 := 0
nAux     := 0
_cFilOri := cFilAnt
aTitBx   := {}
aLogErro := {}

DbSelectArea(cAliasTmp)
(cAliasTmp)->(DbGoTop())
Count To nTotal
ProcRegua(nTotal)

If !Empty(cMV_PAR03)
	cHistor := cMV_PAR03
Else	
	cHistor := "CANC. BX LOTE: "+cMV_PAR02
EndIf

(cAliasTmp)->(DbGoTop())
While ! (cAliasTmp)->(EoF()) .And. !lErroCanc

	aBaixa   := {}
	nAtual++
	IncProc('Cancelando Baixas ' + cValToChar(nAtual) + ' de ' + cValToChar(nTotal) + '...')

	aTitBx      := {}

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
	aAdd( aBaixa, {"E1_FILIAL"   , SE1->E1_FILIAL    , Nil } )
	aAdd( aBaixa, {"E1_PREFIXO"  , SE1->E1_PREFIXO   , Nil } )
	aAdd( aBaixa, {"E1_NUM"      , SE1->E1_NUM       , Nil } )
	aAdd( aBaixa, {"E1_PARCELA"  , SE1->E1_PARCELA   , Nil } )
	aAdd( aBaixa, {"E1_TIPO"     , SE1->E1_TIPO      , Nil } )
	aAdd( aBaixa, {"E1_CLIENTE"  , SE1->E1_CLIENTE   , Nil } )
	aAdd( aBaixa, {"E1_LOJA"     , SE1->E1_LOJA      , Nil } )  
	//Chamado 001041 - cancela a baixa do lote (sem AUTSEQ a FINA070 cancela a primeira baixa do titulo)
	cSeqLote := fSeqLote(cMV_PAR02)
	If Empty(cSeqLote)
		lErroCanc  := .T.
		cTextoErro += "Baixa do lote " + AllTrim(cMV_PAR02) + " não localizada (ou já cancelada) para o título: "+SE1->E1_FILIAL+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO + CRLF
	Else
		aAdd( aBaixa, {"AUTSEQ"  , cSeqLote          , Nil } )
	EndIf
	lMsErroAuto 	:= .F.
	lAutoErrNoFile  := .T.
	lMsHelpAuto 	:= .T.
	_cF715NCC := ""
	If !lErroCanc
	   	MSExecAuto({|x,y| Fina070(x,y)},aBaixa,5)
	EndIf
	If !Empty(_cF715NCC) //Chamado 001091 - a NCC da Razao Especial F nao foi excluida: desfaz o lote
		lMsErroAuto := .T.
		cTextoErro  += _cF715NCC + CRLF
	EndIf
	If lErroCanc
		//Chamado 001041 - mensagem ja gravada acima
	ElseIf lMsErroAuto
		lErroCanc  := .T.
		cTextoErro += "Houve erros na Baixa do titulo, segue inconsistencia a baixo para analise:" + CRLF
		aLogErro := GetAutoGRLog()
		For nAux := 1 To Len(aLogErro)
			cTextoErro += aLogErro[nAux] + CRLF
		Next
	Else
		cTextoErro += "Canc. Baixa de Título com sucesso: "+SE1->E1_FILIAL+SE1->E1_CLIENTE+SE1->E1_LOJA+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO + CRLF
	Endif
	//Volta a Empresa Original e o número da Empresa
	If _cFilOri <> cFilAnt
		cFilAnt := _cFilOri
		cNumEmp := cEmpAnt + cFilAnt
		OpenFile(cNumEmp)
	Endif

	(cAliasTmp)->(DbSkip())

EndDo

(cAliasRA)->(DbGoTop())
While ! (cAliasRA)->(EoF()) .And. !lErroCanc
	nAtual++
	IncProc('Cancelando RAs e NCCs ' + cValToChar(nAtual) + ' de ' + cValToChar(nTotal) + '...')

	aTitBx      := {}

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
	nSaldoE1 := (cAliasRA)->E1_SALDO	
	dbSelectArea("SE5")
	DbSetOrder(7)
	cChav:=SE1->E1_FILIAL+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO+SE1->E1_CLIENTE+SE1->E1_LOJA
	aGDData := {} //MIT031 - sequencia de baixa por titulo (antes acumulava entre os titulos)
	cSeqLote := fSeqLote(cMV_PAR02, "RA") //Chamado 001041 - sequencia da baixa ativa do lote
	If Empty(cSeqLote)
		lErroCanc  := .T.
		cTextoErro += "Baixa do lote " + AllTrim(cMV_PAR02) + " não localizada (ou já cancelada) para o título: "+SE1->E1_FILIAL+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO + CRLF
	EndIf
	dbSelectArea("SE5")
	dbSeek(cChav)
	While !lErroCanc .And. !Eof() .And. E5_FILIAL+E5_PREFIXO+E5_NUMERO+E5_PARCELA+E5_TIPO+E5_CLIFOR+E5_LOJA == cChav
		If E5_SITUACA==" " .And. E5_LOTE == cMV_PAR02 .And. AllTrim(E5_SEQ) == cSeqLote
			Sel070Baixa("VL /V2 /BA /RA /CP /LJ /"+MV_CRNEG	,SE1->E1_PREFIXO	,SE1->E1_NUM    ,SE1->E1_PARCELA            ;
                                                            ,SE1->E1_TIPO		,/*nTotAdto*/	,/*lBaixaAbat*/             ;
                                                            ,SE1->E1_CLIENTE    ,SE1->E1_LOJA   ,/*nVlrBaixa*/	            ;
                                                            ,/*lTransf*/	    ,/*lBxCec*/     ,/*lBxLiq*/                 ;
                                                            ,/*lSigaloja*/	    ,/*lTipBxCP*/   ,/*cSeq*/   ,/*nTotComp*/   )
        
            If !Empty(aBaixaSE5)
                aSort(aBaixaSE5,,,{|x,y|x[9]<y[9]}) //Ordena pela Sequencia da Baixa
                If (nSeqBx := aScan(aBaixaSE5, {|x|x[7]==SE5->E5_DATA .And. x[8]==SE5->E5_VALOR .And. AllTrim(x[9])==AllTrim(SE5->E5_SEQ)})) > 0
                    aAdd(aGDData,{SE5->(Recno()),nSeqBx})
                EndIf
            EndIf
            aBaixaSE5 := {}
			aBaixa  :=  {   {"E1_FILIAL"    ,SE5->E5_FILIAL     ,Nil    },;
							{"E1_PREFIXO"   ,SE5->E5_PREFIXO    ,Nil    },;
							{"E1_NUM"       ,SE5->E5_NUMERO     ,Nil    },;
							{"E1_PARCELA"   ,SE5->E5_PARCELA    ,Nil    },;
							{"E1_TIPO"      ,SE5->E5_TIPO       ,Nil    },;
							{"AUTMOTBX"     ,"CANC. EM MASSA"   ,Nil    },;
							{"AUTDTBAIXA"   ,dDataBase          ,Nil    },;
							{"AUTDTCREDITO" ,dDataBase          ,Nil    },;
							{"AUTHIST"      ,cHistor            ,Nil    },;
							{"AUTJUROS"     ,0                  ,Nil,.T.},;
							{"AUTVALREC"    ,SE5->E5_VALOR      ,Nil    },;
							{"AUTSEQ"       ,SE5->E5_SEQ        ,Nil    }   } //Chamado 001041 - baixa deste lote
			lMsErroAuto 	:= .F.
			lAutoErrNoFile  := .T.
			lMsHelpAuto 	:= .T.
			//MIT031 - usa a sequencia localizada para ESTE titulo; sem sequencia, aborta o lote
			If Empty(aGDData)
				lErroCanc  := .T.
				cTextoErro += "Sequência da baixa do lote não localizada para o título: "+SE1->E1_FILIAL+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO + CRLF
				Exit
			EndIf
	        MSExecAuto({|x,y,z,w|Fina070(x,y,z,w)},aBaixa,5,.F.,aGDData[Len(aGDData)][2])
			If lMsErroAuto
				lErroCanc  := .T.
				cTextoErro += "Houve erros no Cancelamento Baixa do titulo, segue inconsistencia a baixo para analise:" + CRLF
				aLogErro := GetAutoGRLog()
				For nAux := 1 To Len(aLogErro)
					cTextoErro += aLogErro[nAux] + CRLF
				Next
			Else
				cTextoErro += "Cancemento da Baixa de Título com sucesso: "+SE1->E1_FILIAL+SE1->E1_CLIENTE+SE1->E1_LOJA+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO + CRLF
				If AllTrim(SE1->E1_LOTE) == AllTrim(cMV_PAR02) //Chamado 001041 - preserva o lote posterior
					dbSelectArea("SE1")
					RecLock("SE1")
					SE1->E1_LOTE:=" "
					MsUnLock()
				EndIf
			End
			Exit
		End
		dbSkip()
	End

//Volta a Empresa Original e o número da Empresa
If _cFilOri <> cFilAnt
	cFilAnt := _cFilOri
	cNumEmp := cEmpAnt + cFilAnt
	OpenFile(cNumEmp)
Endif
	
	(cAliasRA)->(DbSkip())
EndDo

(cAliasCP)->(DbGoTop())
While !(cAliasCP)->(EoF()) .And. !lErroCanc
	nAtual++
	IncProc('Baixandos Titulos a Pagar ' + cValToChar(nAtual) + ' de ' + cValToChar(nTotal) + '...')

	aTitBx      := {}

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
	aBaixa :=	{	{"E2_FILIAL"	,SE2->E2_FILIAL		,Nil    },;
					{"E2_PREFIXO"	,SE2->E2_PREFIXO	,Nil    },;
					{"E2_NUM"		,SE2->E2_NUM		,Nil    },;
					{"E2_PARCELA"	,SE2->E2_PARCELA	,Nil    },;
					{"E2_TIPO"		,SE2->E2_TIPO		,Nil    },;
					{"E2_FORNECE"	,SE2->E2_FORNECE	,Nil    },;
					{"E2_LOJA"		,SE2->E2_LOJA		,Nil    };
				}
	lMsErroAuto 	:= .F.
	lAutoErrNoFile  := .T.
	lMsHelpAuto 	:= .T.
	//Chamado 001041 - posicao da baixa do lote (sem ela a FINA080 cancela a primeira baixa do titulo)
	nOpBxCP := fOpBxCP(cMV_PAR02)
	If nOpBxCP > 0
		MSExecAuto({|x,y,z,w| Fina080(x,y,z,w)},aBaixa,5,.F.,nOpBxCP)
	EndIf
	If nOpBxCP == 0
		lErroCanc  := .T.
		cTextoErro += "Baixa do lote " + AllTrim(cMV_PAR02) + " não localizada (ou já cancelada) para o título: "+SE2->E2_FILIAL+SE2->E2_FORNECE+SE2->E2_LOJA+SE2->E2_PREFIXO+SE2->E2_NUM+SE2->E2_PARCELA+SE2->E2_TIPO + CRLF
	ElseIf lMsErroAuto
		lErroCanc  := .T.
		cTextoErro += "Houve erros no Cancelamento da Baixa do titulo, segue inconsistencia a baixo para analise:" + CRLF
		aLogErro := GetAutoGRLog()
		For nAux := 1 To Len(aLogErro)
			cTextoErro += aLogErro[nAux] + CRLF
		Next
	Else
		cTextoErro += "Cancelamento da Baixa de Título com sucesso: "+SE2->E2_FILIAL+SE2->E2_FORNECE+SE2->E2_LOJA+SE2->E2_PREFIXO+SE2->E2_NUM+SE2->E2_PARCELA+SE2->E2_TIPO + CRLF
		If AllTrim(SE2->E2_LOTE) == AllTrim(cMV_PAR02) //Chamado 001041 - preserva o lote posterior
			dbSelectArea("SE2")
			RecLock("SE2")
			SE2->E2_LOTE:=" "
			MsUnLock()
		EndIf
	EndIf
	//Volta a Empresa Original e o número da Empresa
	If _cFilOri <> cFilAnt
		cFilAnt := _cFilOri
		cNumEmp := cEmpAnt + cFilAnt
		OpenFile(cNumEmp)
	Endif

	(cAliasCP)->(DbSkip())
EndDo

//Chamado 000821 - Edson Bella - 09/09/2026 - Estorno do Movimento Bancario (SE5) gerado pela compensacao/Floor Plan.
//Os 3 loops acima cancelam a baixa de cada titulo (CR/RA-NCC/CP), mas so o loop de RA/NCC
//localiza e reverte o SE5 vinculado. Os titulos CR (maioria do lote) nao passam por essa
//busca, entao o movimento bancario do lote nunca era estornado. Aqui buscamos o SE5 pela
//chave 5 (lote), conferimos a data do movimento e estornamos via ExecAuto FINA100.

IncProc("Extornando movimento bancário para o lote "+cMV_PAR02+"...")

dbSelectArea("SE5")
SE5->(DbSetOrder(5))
If !lErroCanc .And. SE5->(DbSeek(xFilial("SE5") + cMV_PAR02))
	While !SE5->(Eof()) .And. SE5->E5_FILIAL == xFilial("SE5") .And. AllTrim(SE5->E5_LOTE) == AllTrim(cMV_PAR02)

		//MIT031 - Somente o movimento consolidado (FINA100, sem titulo vinculado). Os movimentos das
		//baixas individuais ja foram estornados no cancelamento de cada titulo (FINA070/FINA080).
		//Nao filtra mais por E5_DATA = Data da Baixa: desde o chamado 000821 o consolidado e gravado
		//na Data Credito.
		If SE5->E5_SITUACA <> "C" .And. Empty(SE5->E5_NUMERO) .And. SE5->E5_RECPAG == "R" .And. ;
		   !Empty(SE5->E5_BANCO) .And. (AllTrim(SE5->E5_ORIGEM) == "F0143201" .Or. SE5->E5_TIPODOC == "DH")

			_nRecSE5 := SE5->(Recno())

			aFINA100 :=	{	{"E5_FILIAL"	,SE5->E5_FILIAL		,Nil    },;
							{"E5_NUMERO"	,SE5->E5_NUMERO	    ,Nil    },;
							{"E5_PREFIXO"	,SE5->E5_PREFIXO	,Nil    },;
							{"E5_NUMERO"	,SE5->E5_NUMERO		,Nil    },;
							{"E5_PARCELA"	,SE5->E5_PARCELA	,Nil    },;
							{"E5_TIPO"		,SE5->E5_TIPO		,Nil    },;
							{"E5_DATA"		,SE5->E5_DATA		,Nil    },;
							{"E5_VALOR"		,SE5->E5_VALOR		,Nil    }   ;
						}

			lMsErroAuto 	:= .F.
			lAutoErrNoFile  := .T.
			lMsHelpAuto 	:= .T.

			//Chamado 001058 - operacao 5 (Exclusao) mantida: a 6 (Cancelamento) usa a mesma trava padrao (E5_RECONC x MV_BXCONC,
			//FINA100.PRX:2640) e nao enxerga a FK5_DTCONC. A trava do lote e a fVldConc/F715CONC, antes de qualquer cancelamento.
			MSExecAuto({|x,y,z| Fina100(x,y,z)},0,aFINA100,5)
			
			If lMsErroAuto
				lErroCanc  := .T.
				cTextoErro += "Houve erros no estorno do Movimento Bancario (SE5) do lote "+cMV_PAR02+", segue inconsistencia a baixo para analise:" + CRLF
				aLogErro := GetAutoGRLog()
				For nAux := 1 To Len(aLogErro)
					cTextoErro += aLogErro[nAux] + CRLF
				Next
			Else
				cTextoErro += "Estorno do Movimento Bancario com sucesso: Lote "+cMV_PAR02+" - Número "+AllTrim(SE5->E5_NUMERO)+" - Valor "+cValToChar(SE5->E5_VALOR) + CRLF
			EndIf

			Exit //MIT031 - um unico consolidado por lote: estorna uma unica vez

		EndIf

		SE5->(DbSkip())
	EndDo
EndIf

cTextoErro += 'Dos [' + cValToChar(nTotal) + '] registros, foram processados [' + cValToChar(nTotMarc) + '] registros' + CRLF

//MIT031 - Rollback, log e mensagens passaram para F715AUX1 (fora da transacao)

FWRestArea(aArea)
Return

Static Function xSelRANCC(_lLimpa)
//--- Declaração de Variáveis ---
Local cQryDados  As Character
Local nTotal     As Number
Local nAtual     As Number
Local _cTitCo    As Character

//--- Inicialização de Variáveis ---
cQryDados := ''
nTotal    := 0
nAtual    := 0
_cTitCo   := ""

If _lLimpa
	(cAliasRA)->(AvZap())
End

cQryDados += "SELECT DISTINCT"+ CRLF
cQryDados += "  SE1.E1_FILORIG AS FILORIG, SE1.E1_FILIAL AS XEMP, SE1.E1_XDIVIS AS XDIVIS, SE1.E1_PREFIXO AS PREFIXO, SE1.E1_NUM AS NUMERO, SE1.E1_TIPO AS TIPO,  SE1.E1_CLIENTE AS CLIENTE, "+ CRLF
cQryDados += "  SE1.E1_LOJA AS LOJA, SE1.E1_SALDO AS SALDO, SE1.E1_BAIXA AS BAIXA, SE1.E1_VALOR AS VALOR, SE1.R_E_C_N_O_ RECSE1, SE1.E1_PARCELA AS PARCELA, E1_NUM||E1_TIPO ||E1_LOJA AS DOCUMENTO,"+ CRLF
cQryDados += "  SE1.E1_NOMCLI, SE1.E1_XNUMATR, SE1.E1_XREFER, SE1.E1_XTPSAP, SE1.E1_EMISSAO AS EMISSAO " + CRLF // CAMPOS NOVOS
cQryDados += "FROM "+RetSqlName("SE1")+" SE1 "+ CRLF
cQryDados += "WHERE "+ CRLF
cQryDados += " SE1.E1_TIPO IN ('NCC','RA') "+ CRLF
cQryDados += " AND SE1.D_E_L_E_T_ = ' ' "+ CRLF
//Chamado 001041 - baixa ativa deste lote na SE5 (o E1_LOTE guarda so o ultimo lote do titulo)
cQryDados += " AND EXISTS (SELECT 1 " + fSqlBxLote(MV_PAR02, "P") + CRLF
cQryDados += "   AND A.E5_FILIAL = SE1.E1_FILIAL AND A.E5_PREFIXO = SE1.E1_PREFIXO AND A.E5_NUMERO = SE1.E1_NUM "+ CRLF
cQryDados += "   AND A.E5_PARCELA = SE1.E1_PARCELA AND A.E5_TIPO = SE1.E1_TIPO AND A.E5_CLIFOR = SE1.E1_CLIENTE "+ CRLF
cQryDados += "   AND A.E5_LOJA = SE1.E1_LOJA AND A.E5_DATA = '"+DTOS(MV_PAR01)+"') "+ CRLF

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
	(cAliasRA)->OK          := cMarcaZ0
	(cAliasRA)->E1_FILORIG  := QRYDADTMP->FILORIG
	(cAliasRA)->E1_FILIAL   := QRYDADTMP->XEMP
	(cAliasRA)->E1_XDIVIS   := QRYDADTMP->XDIVIS
	(cAliasRA)->REGCON      := _cTitCo
	(cAliasRA)->E1_PREFIXO  := QRYDADTMP->PREFIXO
	(cAliasRA)->E1_NUM      := QRYDADTMP->NUMERO
	(cAliasRA)->E1_TIPO     := QRYDADTMP->TIPO
	(cAliasRA)->E1_PARCELA  := QRYDADTMP->PARCELA
	(cAliasRA)->E1_CLIENTE  := QRYDADTMP->CLIENTE
	(cAliasRA)->E1_LOJA     := QRYDADTMP->LOJA
	(cAliasRA)->E1_XNOME    := QRYDADTMP->E1_NOMCLI
	(cAliasRA)->E1_EMISSAO  := Stod(QRYDADTMP->EMISSAO)
	(cAliasRA)->E1_VALOR    := QRYDADTMP->VALOR
	(cAliasRA)->E1_SALDO    := QRYDADTMP->SALDO
	(cAliasRA)->RECSE1      := QRYDADTMP->RECSE1
	(cAliasRA)->E1_BAIXA    := Stod(QRYDADTMP->BAIXA)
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
End

Return

Static Function xSelCP(_lLimpa)
//--- Declaração de Variáveis ---
Local cQryDados  As Character
Local nTotal     As Number
Local nAtual     As Number
Local _cTitCo    As Character

//--- Inicialização de Variáveis ---
cQryDados := ''
nTotal    := 0
nAtual    := 0
_cTitCo   := ""

If _lLimpa
	(cAliasCP)->(AvZap())
End

cQryDados += "SELECT DISTINCT"+ CRLF
cQryDados += "  SE2.E2_FILORIG AS FILORIG, SE2.E2_FILIAL AS XEMP, SE2.E2_PREFIXO AS PREFIXO, SE2.E2_NUM AS NUMERO, SE2.E2_TIPO AS TIPO,  SE2.E2_FORNECE AS FORNECE, "+ CRLF
cQryDados += "  SE2.E2_LOJA AS LOJA, SE2.E2_SALDO AS SALDO, SE2.E2_EMISSAO AS EMISSAO, SE2.E2_VALOR AS VALOR, SE2.R_E_C_N_O_ RECSE2, SE2.E2_PARCELA AS PARCELA, E2_NUM||E2_TIPO ||E2_LOJA AS DOCUMENTO,"+ CRLF
cQryDados += "  SE2.E2_NOMFOR, SE2.E2_XNUMATR, SE2.E2_XREFERE, SE2.E2_XTPSAP, SE2.E2_BAIXA, " + CRLF // CAMPOS NOVOS
cQryDados += "  2 AS ORIGEM "+ CRLF
cQryDados += "FROM "+RetSqlName("SE2")+" SE2 "+ CRLF
cQryDados += "WHERE "+ CRLF
cQryDados += " SE2.E2_TIPO NOT IN ('NDF','PA') "+ CRLF
cQryDados += " AND SE2.D_E_L_E_T_ = ' ' "+ CRLF
//Chamado 001041 - baixa ativa deste lote na SE5 (o E2_LOTE guarda so o ultimo lote do titulo)
cQryDados += " AND EXISTS (SELECT 1 " + fSqlBxLote(MV_PAR02, "P") + CRLF
cQryDados += "   AND A.E5_FILIAL = SE2.E2_FILIAL AND A.E5_PREFIXO = SE2.E2_PREFIXO AND A.E5_NUMERO = SE2.E2_NUM "+ CRLF
cQryDados += "   AND A.E5_PARCELA = SE2.E2_PARCELA AND A.E5_TIPO = SE2.E2_TIPO AND A.E5_CLIFOR = SE2.E2_FORNECE "+ CRLF
cQryDados += "   AND A.E5_LOJA = SE2.E2_LOJA AND A.E5_DATA = '"+DTOS(MV_PAR01)+"') "+ CRLF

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
	(cAliasCP)->OK          := cMarcaZ0
	(cAliasCP)->E2_FILORIG  := QRYDADTMP->FILORIG
	(cAliasCP)->E2_FILIAL   := QRYDADTMP->XEMP
	(cAliasCP)->REGCON      := _cTitCo
	(cAliasCP)->E2_PREFIXO  := QRYDADTMP->PREFIXO
	(cAliasCP)->E2_NUM      := QRYDADTMP->NUMERO
	(cAliasCP)->E2_TIPO     := QRYDADTMP->TIPO
	(cAliasCP)->E2_PARCELA  := QRYDADTMP->PARCELA
	(cAliasCP)->E2_FORNECE  := QRYDADTMP->FORNECE
	(cAliasCP)->E2_LOJA     := QRYDADTMP->LOJA
	(cAliasCP)->E2_NOMFOR   := QRYDADTMP->E2_NOMFOR
	(cAliasCP)->E2_EMISSAO  := Stod(QRYDADTMP->EMISSAO)
	(cAliasCP)->E2_VALOR    := QRYDADTMP->VALOR
	(cAliasCP)->E2_SALDO    := QRYDADTMP->SALDO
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
End

QRYDADTMP->(DbCloseArea())
(cAliasTmp)->(DbGoTop())

Return

Static Function SetFields(cOpt)
Local aRet As Array
aRet := {}
//Adiciona as colunas que serão criadas na temporária

IF cOpt = 'CR' .Or. cOpt = 'RA'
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

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fSeqLote
Chamado 001041 - Sequencia (E5_SEQ) da baixa ativa, feita pelo lote informado (historico "BX LOTE: " + lote) e sem
estorno, do titulo posicionado. Vazio se nao houver.
cTipo: "CR" titulo a receber (SE1), "RA" RA/NCC (SE1, baixa com E5_RECPAG = P), "CP" titulo a pagar (SE2).
@author Joni
@since 04/12/2026
/*/
//-----------------------------------------------------------------------------
Static Function fSeqLote(cLote, cTipo)
Local cAliasQ := GetNextAlias()
Local cQry    := ""
Local cRet    := ""

Default cTipo := "CR"

cQry := "SELECT MAX(A.E5_SEQ) E5_SEQ " + fSqlBxLote(cLote, IIf(cTipo == "CR", "R", "P"))
cQry += "   AND A.E5_FILIAL  = '" + xFilial("SE5") + "' "
If cTipo == "CP"
	cQry += "   AND A.E5_PREFIXO = '" + SE2->E2_PREFIXO + "' "
	cQry += "   AND A.E5_NUMERO  = '" + SE2->E2_NUM     + "' "
	cQry += "   AND A.E5_PARCELA = '" + SE2->E2_PARCELA + "' "
	cQry += "   AND A.E5_TIPO    = '" + SE2->E2_TIPO    + "' "
	cQry += "   AND A.E5_CLIFOR  = '" + SE2->E2_FORNECE + "' "
	cQry += "   AND A.E5_LOJA    = '" + SE2->E2_LOJA    + "' "
Else
	cQry += "   AND A.E5_PREFIXO = '" + SE1->E1_PREFIXO + "' "
	cQry += "   AND A.E5_NUMERO  = '" + SE1->E1_NUM     + "' "
	cQry += "   AND A.E5_PARCELA = '" + SE1->E1_PARCELA + "' "
	cQry += "   AND A.E5_TIPO    = '" + SE1->E1_TIPO    + "' "
	cQry += "   AND A.E5_CLIFOR  = '" + SE1->E1_CLIENTE + "' "
	cQry += "   AND A.E5_LOJA    = '" + SE1->E1_LOJA    + "' "
EndIf

MPSysOpenQuery(cQry, cAliasQ)
If !(cAliasQ)->(EoF())
	cRet := AllTrim((cAliasQ)->E5_SEQ)
EndIf
(cAliasQ)->(DbCloseArea())

Return cRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fSqlBxLote
Chamado 001041 - Trecho SQL (FROM + WHERE, alias A na SE5) das baixas ativas do lote: historico "BX LOTE: " + lote,
nao canceladas e sem registro de estorno na mesma sequencia.
@author Joni
@since 08/12/2026
/*/
//-----------------------------------------------------------------------------
Static Function fSqlBxLote(cLote, cRecPag)
Local cTabSE5 := RetSqlName("SE5")
Local cQry    := ""

cQry := "  FROM " + cTabSE5 + " A "
cQry += " WHERE A.E5_RECPAG  = '" + cRecPag + "' "
cQry += "   AND A.E5_TIPODOC IN ('BA','VL') "
cQry += "   AND A.E5_SITUACA <> 'C' "
cQry += "   AND RTRIM(A.E5_HISTOR) = 'BX LOTE: " + AllTrim(cLote) + "' "
cQry += "   AND A.D_E_L_E_T_ = ' ' "
cQry += "   AND NOT EXISTS (SELECT 1 FROM " + cTabSE5 + " B "
cQry += "                    WHERE B.E5_FILIAL  = A.E5_FILIAL "
cQry += "                      AND B.E5_PREFIXO = A.E5_PREFIXO "
cQry += "                      AND B.E5_NUMERO  = A.E5_NUMERO "
cQry += "                      AND B.E5_PARCELA = A.E5_PARCELA "
cQry += "                      AND B.E5_TIPO    = A.E5_TIPO "
cQry += "                      AND B.E5_CLIFOR  = A.E5_CLIFOR "
cQry += "                      AND B.E5_LOJA    = A.E5_LOJA "
cQry += "                      AND B.E5_SEQ     = A.E5_SEQ "
cQry += "                      AND B.E5_TIPODOC = 'ES' "
cQry += "                      AND B.D_E_L_E_T_ = ' ') "

Return cQry

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fOpBxCP
Chamado 001041 - Posicao, na lista de baixas da FINA080 (Sel080Baixa, em ordem de sequencia), da baixa do titulo a
pagar posicionado (SE2) feita pelo lote informado. 0 se nao houver.
@author Joni
@since 08/12/2026
/*/
//-----------------------------------------------------------------------------
Static Function fOpBxCP(cLote)
Local cSeq       := fSeqLote(cLote, "CP")
Local nRet       := 0
Local nTotAdto   := 0
Local lBaixaAbat := .F.
Private lF080Auto := .T.

If !Empty(cSeq)
	aBaixaSE5 := {}
	Sel080Baixa("VL /BA /CP /", SE2->E2_PREFIXO, SE2->E2_NUM, SE2->E2_PARCELA, SE2->E2_TIPO, @nTotAdto, @lBaixaAbat, ;
	            SE2->E2_FORNECE, SE2->E2_LOJA, .F., .T., .F., 0, .F., .F., .F., 0, SE2->E2_IDENTEE, .F., SE2->E2_FILORIG)
	aSort(aBaixaSE5,,,{|x,y| x[9] < y[9]})
	nRet := aScan(aBaixaSE5, {|x| AllTrim(x[9]) == cSeq})
	aBaixaSE5 := {}
EndIf

Return nRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fVldCtaBco
Chamado 001041 (GAP227) - Baixas do lote contabilizadas na modalidade 1 (E5_XBXCTB = 1) usam a conta do
banco pelo Banco Emp (A6_CONTA da SA6 com A6_FILIAL = E5_XBXFIL e A6_XBCOEM = E5_XBCOEM). O estorno contabil
do cancelamento usa a conta de hoje: se o cadastro mudou depois da contabilizacao, o estorno sairia em outra
conta. Nesse caso o cancelamento do lote e recusado antes de comecar.
Conferencia pelo rastro contabil (CV3 -> CT2). Sem o campo E5_XBXCTB (antes do UPD) ou sem rastro, nao bloqueia.
@author Joni
@since 04/12/2026
@return Logical, .T. pode cancelar
/*/
//-----------------------------------------------------------------------------
Static Function fVldCtaBco(cLote, dBaixa)
Local cErro := ""

If SE5->(FieldPos("E5_XBXCTB")) > 0
	fEspera({|| cErro := fCtaBcoLt(cLote, dBaixa)}, "Conferindo a conta contábil do banco do lote...")
EndIf

If !Empty(cErro)
	FWAlertWarning("Não é possível cancelar o lote " + AllTrim(cLote) + ": " + cErro + ". " + ;
	               "O estorno contábil sairia em conta diferente da usada na baixa. Volte a conta do banco ou acione a Contabilidade.", "Atenção")
	Return .F.
EndIf

Return .T.

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fCtaBcoLt
Chamado 001091 - Regra do fVldCtaBco (chamado 001041) lida pela chave: baixas do lote pela filial + data (indice 1 da
SE5), rastro pela CV3 (indice 3, filial + tabela + registro de origem) e o lancamento direto no registro da CT2.
@author Joni
@since 22/12/2026
@return Character, vazio se pode cancelar; senao o motivo
/*/
//-----------------------------------------------------------------------------
Static Function fCtaBcoLt(cLote, dBaixa)
Local aArea   := FWGetArea()
Local cAliasQ := GetNextAlias()
Local cQry    := ""
Local cFilCV3 := fFilTab("CV3")
Local cErro   := ""
Local cRecs   := ""
Local cConta  := ""
Local aMov    := {} //{RECNO da SE5, Banco Emp, filial da SA6, lancamentos achados, lancamentos na conta de hoje, conta de hoje}
Local aConta  := {} //{filial + Banco Emp, conta}
Local nX      := 0
Local nY      := 0
Local nPos    := 0
Local nTamRec := TamSX3("CV3_RECORI")[1]

Default dBaixa := CToD("")

cQry := "SELECT SE5.R_E_C_N_O_ RECSE5, SE5.E5_XBCOEM, SE5.E5_XBXFIL "
cQry += "  FROM " + RetSqlName("SE5") + " SE5 "
cQry += " WHERE SE5.E5_FILIAL IN (" + fFilTab("SE5") + ") "
If !Empty(dBaixa)
	cQry += "   AND SE5.E5_DATA = '" + DToS(dBaixa) + "' "
EndIf
cQry += "   AND SE5.E5_XBXCTB  = '1' "
cQry += "   AND SE5.E5_SITUACA <> 'C' "
cQry += "   AND SE5.E5_LA      = 'S' "
cQry += "   AND RTRIM(SE5.E5_HISTOR) = 'BX LOTE: " + AllTrim(cLote) + "' "
cQry += "   AND SE5.D_E_L_E_T_ = ' ' "
cQry += " ORDER BY SE5.R_E_C_N_O_ "
MPSysOpenQuery(cQry, cAliasQ)
While !(cAliasQ)->(EoF())
	aAdd(aMov, {(cAliasQ)->RECSE5, (cAliasQ)->E5_XBCOEM, (cAliasQ)->E5_XBXFIL, 0, 0, ""})
	(cAliasQ)->(DbSkip())
EndDo
(cAliasQ)->(DbCloseArea())

//Conta de hoje do Banco Emp
For nX := 1 To Len(aMov)
	nPos := aScan(aConta, {|x| x[1] == aMov[nX][3] + aMov[nX][2]})
	If nPos == 0
		cConta := ""
		cQry := "SELECT MAX(SA6.A6_CONTA) A6_CONTA FROM " + RetSqlName("SA6") + " SA6 "
		cQry += " WHERE SA6.A6_FILIAL = '" + aMov[nX][3] + "' AND SA6.A6_XBCOEM = '" + aMov[nX][2] + "' AND SA6.D_E_L_E_T_ = ' ' "
		MPSysOpenQuery(cQry, cAliasQ)
		If !(cAliasQ)->(EoF())
			cConta := AllTrim((cAliasQ)->A6_CONTA)
		EndIf
		(cAliasQ)->(DbCloseArea())
		aAdd(aConta, {aMov[nX][3] + aMov[nX][2], cConta})
		nPos := Len(aConta)
	EndIf
	aMov[nX][6] := aConta[nPos][2]
Next nX

//Rastro contabil, em blocos de 50 baixas
DbSelectArea("CT2")
For nX := 1 To Len(aMov) Step 50
	cRecs := ""
	For nY := nX To Min(nX + 49, Len(aMov))
		//O CV3_RECORI e texto: o numero pode estar alinhado a esquerda ou a direita
		cRecs += IIf(Empty(cRecs), "", ",") + "'" + PadR(cValToChar(aMov[nY][1]), nTamRec) + "','" + PadL(cValToChar(aMov[nY][1]), nTamRec) + "','" + ;
		         PadR(Str(aMov[nY][1], 10), nTamRec) + "'"
	Next nY
	cQry := "SELECT CV3.CV3_RECORI, CV3.CV3_RECDES FROM " + RetSqlName("CV3") + " CV3 "
	cQry += " WHERE CV3.CV3_FILIAL IN (" + cFilCV3 + ") "
	cQry += "   AND CV3.CV3_TABORI = 'SE5' "
	cQry += "   AND CV3.CV3_RECORI IN (" + cRecs + ") "
	cQry += "   AND CV3.D_E_L_E_T_ = ' ' "
	MPSysOpenQuery(cQry, cAliasQ)
	While !(cAliasQ)->(EoF())
		nPos := aScan(aMov, {|x| x[1] == Val((cAliasQ)->CV3_RECORI)})
		If nPos > 0 .And. Val((cAliasQ)->CV3_RECDES) > 0
			CT2->(DbGoTo(Val((cAliasQ)->CV3_RECDES)))
			If CT2->(!Eof()) .And. !CT2->(Deleted())
				aMov[nPos][4]++
				If !Empty(aMov[nPos][6]) .And. (AllTrim(CT2->CT2_DEBITO) == aMov[nPos][6] .Or. AllTrim(CT2->CT2_CREDIT) == aMov[nPos][6])
					aMov[nPos][5]++
				EndIf
			EndIf
		EndIf
		(cAliasQ)->(DbSkip())
	EndDo
	(cAliasQ)->(DbCloseArea())
Next nX

//Baixa sem lancamento no rastro nao bloqueia (regra do chamado 001041)
For nX := 1 To Len(aMov)
	If aMov[nX][4] > 0
		If Empty(aMov[nX][6])
			cErro := "o Banco Emp " + AllTrim(aMov[nX][2]) + " não foi encontrado no cadastro de bancos da filial " + ;
			         AllTrim(aMov[nX][3]) + " (ou está sem conta contábil)"
		ElseIf aMov[nX][5] == 0
			cErro := "a conta contábil do Banco Emp " + AllTrim(aMov[nX][2]) + " (hoje " + aMov[nX][6] + ;
			         ") foi alterada depois da contabilização das baixas do lote"
		EndIf
		If !Empty(cErro)
			Exit
		EndIf
	EndIf
Next nX

FWRestArea(aArea)
Return cErro
