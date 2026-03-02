#INCLUDE "RWMAKE.CH"
#INCLUDE "TOPCONN.CH" 

/*
=====================================================================================
Programa.:              ZFISF003
Autor....:              CAOA - Evandro A Mariano dos Santos 
Data.....:              04/02/2020
Descricao / Objetivo:   Tela para alterar parametros do fechamento
Doc. Origem:            
Solicitante:            
Uso......:              Faturamento
Obs......:
=====================================================================================
*/

// Disponibilizacao de alteracao dos Parametros
// MV_DATAFIN = Financeiro
// MV_DATAFIS = Faturamento/Compras
// MV_DBLQMOV = Estoque
// MV_NUMLIN = Contabilidade
// MV_NUMMAN = Contabilidade
// Pelo Usuario Contabil

User Function ZFISF003()

Local lUserAut    := .F.

Private dDataFin  := GETMV("MV_DATAFIN")
Private dDataFis  := GETMV("MV_DATAFIS")
Private dDataMov  := GETMV("MV_DBLQMOV")
Private cNumLin   := Transform(GETMV("MV_NUMLIN"), "9999999")
Private cNumMan   := Transform(GETMV("MV_NUMMAN"), "9999999")
Private oDlgFecha

//lUserAut := U_ZGENUSER( RetCodUsr() ,"ZFISF003"	,.T.)
lUserAut := .T.

If lUserAut
  
  SET CENTURY ON
  //@ 227,199 To 404,629 Dialog oDlgFecha Title OemToAnsi("Fechamento.")
  @ 227,199 To 522,629 Dialog oDlgFecha Title OemToAnsi("Fechamento.")
  @ 9,5   Say OemToAnsi("Esta rotina tem  objetivo de permitir o Fechamento/Abertura das operações do") Size 214,18
  @ 23,4  Say OemToAnsi("SIGAFIN, SIGAFIS e SIGAEST, não permitindo alteracoes com data igual ou inferior a mencionada nos parâmetros abaixo:") Size 214,14
  @ 42,20 Say OemToAnsi("Data Limite FIN")      Size 95,08
  @ 53,20 Say OemToAnsi("Data Limite FIS")      Size 95,08
  @ 64,20 Say OemToAnsi("Data Limite EST BLQ")  Size 95,08
  @ 75,20 Say OemToAnsi("Num. Linhas Lanc. Cont. Automático") Size 95,08
  @ 86,20 Say OemToAnsi("Num. Linhas Lanc. Cont. Manual")     Size 95,08
  @ 41,110 Get dDataFin Size 70,10
  @ 52,110 Get dDataFis Size 70,10
  @ 63,110 Get dDataMov Size 70,10
  @ 74,110 Get cNumLin Size 70,10
  @ 85,110 Get cNumMan Size 70,10
  @ 119,96  BMPBUTTON TYPE 1 ACTION GRVFEC()    OBJECT oButtOK
  @ 119,138 BMPBUTTON TYPE 2 ACTION FECHADLG()  OBJECT oButtCc
  ACTIVATE DIALOG oDlgFecha CENTERED

Endif  

Return Nil

Static Function GRVFEC()            

  PUTMV("MV_DATAFIS",dDatafis)
  PUTMV("MV_DATAFIN",dDatafin)
  PUTMV("MV_DBLQMOV",dDataMov)
  PUTMV("MV_NUMLIN",cNumLin)
  PUTMV("MV_NUMMAN",cNumMan)

  SET CENTURY OFF
  //Alert("Alteracao Efetuada!","Ok","INFO")
  FWAlertSuccess("Alteracao Efetuada!", "INFO")
  Close(oDlgFecha)

Return Nil                      


Static Function FECHADLG()
  
  SET CENTURY OFF
  Close(oDlgFecha)

Return Nil

