//Bibliotecas
#Include "Totvs.ch"
#Include "FWMVCDef.ch"
#INCLUDE 'TOPCONN.CH'
#include "rwmake.ch"
#include "TbiConn.ch"
#include "TbiCode.ch"
#include "protheus.ch"

//Variveis Estaticas
Static cTitulo   := "Monitor de importação XML"
Static cAliasMVC := "Z11"

/*/{Protheus.doc} User Function CAA05X01
Monitor de importação XML
@author Robson Melo
@since  15/10/2024
@version 1.0
@type function
@history 15/10/2026;Wanderley M Silva;Implementação Filtro Inteligente Chamado 000871
@history 21/10/2026;Joni;Cancelamento DealerNet: legenda Z11_STATUS '2' = NF Cancelada (gravado pelo CA07XNF)
@history 29/10/2026;Joni;Chamado 000894: NF gerada (verde) com aviso gravado mostra o aviso no Detalhe do Erro
@history 24/11/2026;Joni;Chamado 001001: o monitor é tela (FWMBrowse). Chamado sem interface (job/Schedule, sem
         SmartClient, ou sem ambiente aberto) não abre o browse: grava um aviso no console e sai. Antes, o agendamento
         que aponta para o U_CAA05X01 caía com "variable does not exist CEMPANT" no FWMBrowse():New(), porque o
         Schedule chama a função sem ambiente (sem cEmpAnt/cFilAnt). O job da importação é o U_CA07XNF.
         Detecção igual à dos jobs da CAOA (CAOA68, xCadP10, xCadP19): IsBlind() ou cEmpAnt inexistente.
/*/
User Function CAA05X01()
	Local aArea

	Private oBrowse
	Private aRotina := {}

	//Chamado 001001: sem interface (job/Schedule) ou sem ambiente aberto não há tela para abrir
	If IsBlind() .Or. Type("cEmpAnt") <> "C"
		ConOut("[CAA05X01] " + DtoC(Date()) + " " + Time() + " - Monitor de importacao XML (tela) chamado sem interface (job/Schedule): nada executado. O job da importacao dos XMLs de saida DealerNet e o U_CA07XNF.")
		Return Nil
	EndIf

	aArea := FWGetArea()

	aRotina := MenuDef()

	oBrowse := FWMBrowse():New()
	oBrowse:SetAlias(cAliasMVC)
	oBrowse:SetDescription(cTitulo)
	oBrowse:DisableDetails()
	oBrowse:DisableReport()

	oBrowse:AddLegend( "Z11->Z11_STATUS == '9'", "RED",   "Erro na Importação" )
	oBrowse:AddLegend( "Z11->Z11_STATUS == '1'", "GREEN", "NF Gerada"          )
	oBrowse:AddLegend( "Z11->Z11_STATUS == '2'", "BLACK", "NF Cancelada"       )

	U_CAA05FIL() //Chamado 000871

	oBrowse:Activate()

	FWRestArea(aArea)
Return Nil

/*/{Protheus.doc} MenuDef
Menu de opções na função CAA05X01
@author Robson Melo
@since  15/10/2024
@version 1.0
/*/
Static Function MenuDef()
	Local aRotina := {}

	ADD OPTION aRotina TITLE "Visualizar"           ACTION "VIEWDEF.CAA05X01" OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir"              ACTION "VIEWDEF.CAA05X01" OPERATION 5 ACCESS 0
	ADD OPTION aRotina TITLE "Detalhe do Erro"      ACTION "U_fDetErroZ11"    OPERATION 9 ACCESS 0
	ADD OPTION aRotina TITLE "Rel. Log Erros"       ACTION "U_F01130R1"       OPERATION 6 ACCESS 0
	ADD OPTION aRotina TITLE "Legenda"              ACTION "U_fLegZ11"        OPERATION 9 ACCESS 0
	ADD OPTION aRotina TITLE "Filtro Avançado CAOA" ACTION "U_CAA05FIL"       OPERATION 9 ACCESS 0  //Chamado 000871

Return aRotina

/*/{Protheus.doc} ModelDef
Modelo de dados na função CAA05X01
@author Robson Melo
@since  15/10/2024
@version 1.0
/*/
Static Function ModelDef()
	Local oStruct := FWFormStruct(1, cAliasMVC)
	Local oModel
	Local bPre    := Nil
	Local bPos    := Nil
	Local bCancel := Nil

	oModel := MPFormModel():New("CAA05X0M", bPre, bPos, /*bCommit*/, bCancel)
	oModel:AddFields("Z11MASTER", /*cOwner*/, oStruct)
	oModel:SetDescription("Modelo de dados - " + cTitulo)
	oModel:GetModel("Z11MASTER"):SetDescription("Dados de - " + cTitulo)
	oModel:SetPrimaryKey({"Z11_FILIAL","Z11_NOTA","Z11_SERIE","Z11_CODCLI","Z11_LOJA"})
Return oModel

/*/{Protheus.doc} ViewDef
Visualização de dados na função CAA05X01
@author Robson Melo
@since  15/10/2024
@version 1.0
/*/
Static Function ViewDef()
	Local oModel  := FWLoadModel("CAA05X01")
	Local oStruct := FWFormStruct(2, cAliasMVC)
	Local oView

	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_Z11", oStruct, "Z11MASTER")
	oView:CreateHorizontalBox("TELA", 100)
	oView:SetOwnerView("VIEW_Z11", "TELA")

Return oView

/*/{Protheus.doc} fDetErroZ11
Exibe a mensagem detalhada de erro do registro selecionado no browse Z11.
@author Robson Melo
@since  15/10/2024
@version 1.0
@type User Function
/*/
User Function fDetErroZ11()
	Local cErro  := Alltrim(Z11->Z11_ERRO)
	Local cNota  := Alltrim(Z11->Z11_NOTA)
	Local cSerie := Alltrim(Z11->Z11_SERIE)
	Local cTitLog   := "Detalhe do Erro - NF " + cNota + " / Serie " + cSerie
	Local cTexto := ""
	Local oMemo
	Local oFont
	Local oDlgLog 
	Local cMask := "Arquivos Texto" + "(*.TXT)|*.txt|"
	Local cFile := ""
	
	cTexto := cErro

	//Status '2' (NF Cancelada) também mostra o detalhe: data e protocolo do cancelamento
	If Z11->Z11_STATUS == '2'
		cTitLog := "Detalhe do Cancelamento - NF " + cNota + " / Serie " + cSerie
	ElseIf Z11->Z11_STATUS == '1' .And. !Empty(cErro)
		//Chamado 000894: NF já importada que chegou de novo fica verde, com o Aviso #005 no detalhe
		cTitLog := "Aviso da Importação - NF " + cNota + " / Serie " + cSerie
	ElseIf Z11->Z11_STATUS != '9'
		FWAlertInfo("O registro selecionado não possui erros de importação.")
		Return Nil
	Endif

	If Empty(cErro)
		FWAlertWarning("Nenhuma mensagem de erro foi registrada para este documento.")
		Return Nil
	Endif

	Define Font oFont Name "Mono AS" Size 5, 12

	Define MsDialog oDlgLog Title cTitLog From 3, 0 to 340, 417 Pixel

	@ 5, 5 Get oMemo Var cTexto Memo Size 200, 145 Of oDlgLog Pixel READONLY
	oMemo:bRClicked := { || AllwaysTrue() }
	oMemo:oFont     := oFont

	Define SButton From 153, 175 Type  1 Action oDlgLog:End() Enable Of oDlgLog Pixel
	Define SButton From 153, 145 Type 13 Action ( cFile := cGetFile( cMask, "" ), If( cFile == "", .T., ;
	MemoWrite( cFile, cTexto ) ) ) Enable Of oDlgLog Pixel

	Activate MsDialog oDlgLog Center

Return Nil

/*/{Protheus.doc} fLegZ11
Legendas do Monitor de Importação XML
@author Robson Melo
@since  15/10/2024
@version 1.0
/*/
User Function fLegZ11()
	BrwLegenda(cTitulo, "Legendas", ;
		{{"BR_VERMELHO", "Erro na Importação"}, ;
		 {"BR_VERDE",    "NF Gerada"         }, ;
		 {"BR_PRETO",    "NF Cancelada"      }})
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} CAA05FIL
Programa desenvolvido para realizar filtro avançado no Funções 
Contas a Receber
@type function
@author Edson Bella - TOTVS
@since 11/12/2025
@version 2.0
/*/
//-----------------------------------------------------------------------------
User Function CAA05FIL() //Chamado 000871
	//--- Declaração de Variáveis ---
	Local aArea    As Array
	Local aPergs   As Array
	Local aRet         := {}

	//--- Inicialização de Variáveis ---
	aArea    := FWGetArea()
	aPergs   := {}

    Private xPar1    As Character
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
    Private cFiltro
    
	//Adicionando os parametros do ParamBox
	aAdd(aPergs, {3,"Filtro Avançado 1:", 2, {"Sim","Não"},80,"",.F.})
	aAdd(aPergs, {3,"Filtro Avançado 2:", 2, {"Sim","Não"},80,"",.F.})
	aAdd(aPergs, {3,"Filtro Avançado 3:", 2, {"Sim","Não"},80,"",.F.})
	aAdd(aPergs, {3,"Filtro Avançado 4:", 2, {"Sim","Não"},80,"",.F.})
	aAdd(aPergs, {3,"Filtro Avançado 5:", 2, {"Sim","Não"},80,"",.F.})
	aAdd(aPergs, {3,"Filtro Avançado 6:", 2, {"Sim","Não"},80,"",.F.})

	If ParamBox(aPergs, "Informe os parametros", @aRet , , , .T. /*lCentered*/, 0, 0, , , .T. /*lCanSave*/, .T. /*lUserSave*/)
		fCriaFil()
	EndIf


Return cFiltro
//-----------------------------------------------------------------------------
/*/{Protheus.doc} fCriaFil
Executa a query SQL apropriada com base na seleção do usuário e popula a
tabela temporária usada no browse.
@author Edson Bella - TOTVS
@since 03/12/2025
@type function
/*/
//-----------------------------------------------------------------------------
Static Function fCriaFil() //Chamado 000871
	//--- Declaração de Variáveis ---
	Local cFiltroFil As Character

	cFiltroFil	:= ""

    IF MV_PAR01 = 1
        cFiltroFil	+= If(!Empty(cFiltroFil), " .And. ", "") + U_CAA05FAV('1')
    EndIF
    IF MV_PAR02 = 1
        cFiltroFil	+= If(!Empty(cFiltroFil), " .And. ", "") + U_CAA05FAV('2')
    EndIF
    IF MV_PAR03 = 1
        cFiltroFil	+= If(!Empty(cFiltroFil), " .And. ", "") + U_CAA05FAV('3')
    EndIF
    IF MV_PAR04 = 1
        cFiltroFil	+= If(!Empty(cFiltroFil), " .And. ", "") + U_CAA05FAV('4')
    EndIF
    IF MV_PAR05 = 1
        cFiltroFil	+= If(!Empty(cFiltroFil), " .And. ", "") + U_CAA05FAV('5')
    EndIF
    IF MV_PAR06 = 1
        cFiltroFil	+= If(!Empty(cFiltroFil), " .And. ", "") + U_CAA05FAV('6')
    EndIF

	oBrowse:SetFilterDefault( cFiltroFil )
   	oBrowse:Refresh()


Return

/* ----------------------------------------------------------------------
User Function CAA05FAV
MIT044/GAP019 (ID068) - 3.05: Filtro Avancado CAOA - permite colar uma
lista de titulos, nosso numero ou borderos (um valor por linha) para
filtrar o browse da CAOA68 em massa.
Baseado no padrao fFilAvanc/fGrvFilAdv do ZCREXECREL.prw.
@type   Function
@author Wanderley M Silva
@since  13/08/2026
---------------------------------------------------------------------- */
User Function CAA05FAV(cStr) //Chamado 000871
	Local oDlgFAv
	Local oComboFAv
	Local oMemoFAv
	Local cFilAdv    := ""
    Local cFilAdv2   := ""
	Local aOpcCpo    := {"Emitente","Destinatario","Num. Pedido","Num. Nota","Serie","Status","Cod. Cliente","Loja","Dt. Emissao"}
	Local aCpoReal   := {"Z11_CGCEMI","Z11_CGCDES","Z11_NUMPED","Z11_NOTA","Z11_SERIE","Z11_STATUS","Z11_CODCLI","Z11_LOJA","Z11_EMISSA"}
	Local cStatSel   := aOpcCpo[1]

	DEFINE MSDIALOG oDlgFAv FROM 05,10 TO 455,560 TITLE "Filtro Avançado CAOA " + cStr PIXEL

	@ 010,010 TO 200,270 LABEL "" OF oDlgFAv PIXEL

	@ 020, 015 SAY "Campo:" SIZE 070, 010 OF oDlgFAv PIXEL
	@ 030, 015 MSCOMBOBOX oComboFAv VAR cStatSel ITEMS aOpcCpo SIZE 120, 011 OF oDlgFAv PIXEL

	@ 050, 015 SAY "Lista (um valor por linha):" SIZE 120, 010 OF oDlgFAv PIXEL
	@ 060, 015 GET oMemoFAv VAR cFilAdv OF oDlgFAv MEMO SIZE 245,120 PIXEL

	TButton():New(190, 230, "Aplicar", oDlgFAv, {|| cFilAdv2:= fAplicaFAv(cFilAdv, aCpoReal[Max(1, aScan(aOpcCpo, {|x| x == cStatSel}))], oDlgFAv) }, 040,011, ,,,.T.,,,,,,)
	//TButton():New(190, 190, "Limpar Filtro", oDlgFAv, {|| fLimpaFAv(oDlgFAv) }, 040,011, ,,,.T.,,,,,,)

	ACTIVATE MSDIALOG oDlgFAv CENTERED

Return(cFilAdv2)

/* ----------------------------------------------------------------------
Static Function fAplicaFAv
Monta uma clausula .Or. de igualdade (AllTrim(campo)=='valor') a partir
do texto colado (um valor por linha) e aplica como filtro adicional no
browse da CAOA68 via SetFilterDefault.

CORRECAO (08/09/2026): a versao anterior montava a clausula no formato
SQL "campo IN ('v1','v2')". Esse browse (Z20 via CAOA68) usa o caminho
NATIVO de filtro do FWBrowse (DbSetFilter compilado via macro AdvPL,
no lugar de TCSqlSetFilter) - confirmado por THREAD ERROR em producao/
desenvolvimento: "invalid macro source (SSYacc0105e: Error token
failed, no valid token)" ao tentar compilar "Z20_TITULO IN (...)" como
bloco de codigo AdvPL. "IN" nao e operador valido em expressao AdvPL/
xBase (e sintaxe SQL) - so funciona quando o filtro realmente passa
pelo TCSqlSetFilter, o que NAO e o caso aqui. A cadeia .Or. com
AllTrim()== e valida tanto para compilacao nativa quanto evita
problemas de largura fixa do campo (AllTrim dos dois lados).
@type   Static Function
@author Wanderley M Silva
@since  13/08/2026
---------------------------------------------------------------------- */
Static Function fAplicaFAv(cFilAdv, cCampo, oDlgFAv) //Chamado 000871
	Local aTxt      := {}
	Local cAvancado := ""
	Local nI

	If Empty(AllTrim(cFilAdv))
		MsgInfo("Informe ao menos um valor na lista.", "Filtro Avançado")
		Return
	EndIf

    aTxt := StrTokArr(cFilAdv, Chr(13)+Chr(10))

	For nI := 1 To Len(aTxt)
		If !Empty(AllTrim(aTxt[nI]))
            If TamSX3(cCampo)[3] == "D"
                dDataTmp:= CTOD(AllTrim(aTxt[nI]))
                cDataTmp:= DTOS(dDataTmp)
                cAvancado += If(!Empty(cAvancado), " .Or. ", "") + "DTOS(" + cCampo + ") == '" + cDataTmp + "'"
			Else
                cAvancado += If(!Empty(cAvancado), " .Or. ", "") + "AllTrim(" + cCampo + ") == '" + AllTrim(aTxt[nI]) + "'"
            EndIf
		EndIf
	Next nI

	If Empty(cAvancado)
		MsgInfo("Nenhum valor válido encontrado na lista.", "Filtro Avançado")
	EndIf

	oDlgFAv:End()

Return(cAvancado)

/* ----------------------------------------------------------------------
Static Function fLimpaFAv
Remove o filtro avancado aplicado, voltando o browse ao estado padrao.
@type   Static Function
@author Wanderley M Silva
@since  13/08/2026
---------------------------------------------------------------------- */
Static Function fLimpaFAv(oDlgFAv) //Chamado 000871

	oBrowse:SetFilterDefault("")
	oBrowse:Refresh()

	oDlgFAv:End()

Return
