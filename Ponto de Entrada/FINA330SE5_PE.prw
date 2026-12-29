#Include "Protheus.ch"
#Include "Rwmake.ch"
/*/{Protheus.doc} F330SE5
(Ponto de entrada que permite manipular as 
movimentacoes geradas pela compensacao
Chamado apos a compensacao de todos os ti­tulos.)
@type user function
@author Claudio Guidi  - TOTVS
@since 30/10/2025
@history 06/02/2026 ,Plinio Ribeiro ,Historico da Compensacao (GAP299)
/*/
User Function F330SE5()

    Local cGet1 := Space(80) 
    Local oGet1
    Local oSay1
    Local oDlg
    Local oSButton1
    Local oSButton2

    Private aArray := aClone(ParamIXB) // Array com os registros

    /*
    Caso seja chamado pelo Monitor de Compensação
    não deve exibir a tela de histórico.
    */
    If IsInCallStack( "U_ID64MIT" )	.OR. IsInCallStack( "U_CAZ02" ) .OR. IsInCallStack( "U_ZGerLay" ) .or. isInCallStack( "u_F0121202" )
        Return NIL
    Endif    

    //PCCRFO - 06/02/2026 - Historico da Compensacao (GAP299)
    If FWIsInCallStack("U_F0229910")
        If Type("cHistE5") == "C" .And. !Empty(cHistE5)
            gravaHSE5(cHistE5)
        EndIf
        Return Nil
    EndIf

    DEFINE MSDIALOG oDlg TITLE "Histórico de Compensação" FROM 000, 000 TO 200, 420 COLORS 0, 16777215 PIXEL

    @ 018, 004 SAY oSay1 PROMPT "Histórico da compensação:" SIZE 065, 011 OF oDlg COLORS 0, 16777215 PIXEL
    @ 018, 071 MSGET oGet1 VAR cGet1 Picture "@S30"  SIZE 122, 010 OF oDlg COLORS 0, 16777215 PIXEL

    // Correçãoo aqui: usamos um codeblock e capturamos o valor com oGet1:VarGet()
    DEFINE SBUTTON oSButton1 FROM 049, 063 TYPE 01 OF oDlg ENABLE ;
        ACTION {|| gravaHSE5(cGet1), oDlg:End()}

    DEFINE SBUTTON oSButton2 FROM 049, 110 TYPE 02 OF oDlg ENABLE ;
        ACTION {|| oDlg:End()}

    ACTIVATE MSDIALOG oDlg CENTERED

Return NIL

//-------------------------------------------------------------------------------
Static Function gravaHSE5(cHist)

    Local aArea := SE5->(FwGetArea())
    Local nI    := 0

    For nI := 1 To Len(aArray)
        SE5->(DbGoTo(aArray[nI][2])) // Supondo que aArray[x][2] seja o RECNO da SE5
        RecLock("SE5",.F.)
        SE5->E5_HISTOR := cHist
        SE5->(MsUnLock())
    Next

    FwRestArea(aArea)

Return NIL
