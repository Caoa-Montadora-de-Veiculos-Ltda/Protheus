#Include "Protheus.ch"
#Include "Rwmake.ch"
/*/{Protheus.doc} F450SE5
(Ponto de entrada que permite manipular as 
movimentações geradas pela compensação entre carteiras. 
É chamado após a compensação de todos os títulos.)
@type user function
@author Edson Bella - TOTVS
@since 09/09/2025
/*/
User Function F450SE5()

    Local oGet1
    Local cGet1 := Space(80) 
    Local oSay1
    Local oSButton1
    Local oSButton2

    Private aArray := aClone(ParamIXB) // Array com os registros
    Private nI
    Private nReg

    Static oDlg

      /*
    Caso seja chamado pelo Monitor de Compensação
    não deve exibir a tela de histórico.
    */                                                                                                      
    //Denis Rodrigues - 03/06/2026 -Adicione a U_CAZ02X e U_CAZ02Sch para não mostrar a tela de histórico no schedule da conciliação 
    If IsInCallStack( "U_ID64MIT" )	.OR. IsInCallStack( "U_CAZ02" ) .OR. IsInCallStack( "U_ZGerLay" ) .OR. IsInCallStack( "U_CAZ02X" ) .OR. IsInCallStack( "U_CAZ02Sch" )    
        Return NIL
    Endif    
    
    DEFINE MSDIALOG oDlg TITLE "Histórico de Compensação" FROM 000, 000 TO 200, 420 COLORS 0, 16777215 PIXEL

    @ 018, 004 SAY oSay1 PROMPT "Histórico da compensação:" SIZE 065, 011 OF oDlg COLORS 0, 16777215 PIXEL
    @ 018, 071 MSGET oGet1 VAR cGet1 Picture "@S30"  SIZE 122, 010 OF oDlg COLORS 0, 16777215 PIXEL

    // Correção aqui: usamos um codeblock e capturamos o valor com oGet1:VarGet()
    DEFINE SBUTTON oSButton1 FROM 049, 063 TYPE 01 OF oDlg ENABLE ;
        ACTION {|| gravaHSE5(cGet1)}

    DEFINE SBUTTON oSButton2 FROM 049, 110 TYPE 02 OF oDlg ENABLE ;
        ACTION {|| oDlg:End()}

    ACTIVATE MSDIALOG oDlg CENTERED

Return NIL

//-------------------------------------------------------------------------------
Static Function gravaHSE5(cHist)

    Local nI
    Local nReg

    DbSelectArea("SE5")
    nReg := Recno() // Guarda a posição atual

    For nI := 1 To Len(aArray)
        DbGoTo(aArray[nI][2]) // Supondo que aArray[x][2] seja o RECNO da SE5
        RecLock("SE5")
        SE5->E5_HISTOR := cHist
        MsUnLock()
    Next

    DbGoTo(nReg) // Retorna à posição inicial
    oDlg:End()

Return NIL
