#Include 'Protheus.ch'
#Include "TOTVS.CH"
#Include "FONT.CH"
#Include "TopConn.ch"
#Include 'FWEditPanel.ch'
#include "apwizard.ch"

/*/{Protheus.doc} SmallDlg
Exemplo de tela pequena (popup) em ADVPL
@author  Terminal de Informacao
@since   20/06/2024
/*/
User Function ZEICF028()
    Local oDlg
    Local oBtnOk, oBtnCanc
    Local cTitulo     := "Selecione uma Opção"
    Local nPixelAlto  := 200 // Altura em Pixels
    Local nPixelLarg  := 300 // Largura em Pixels
    Local _nCol   	  := 002
    Local _nLinha     := 010
    Local _cOper      := Space(36)
    Local _cNCM       := Space(25)
    Local _cPO        := Space(25)
    Local oNCM
    Local oPO
    Local oRadio
    Local oPanel
    Local _cHabil     := .T.
    Local _cHabil1    := .T.    
    Local _nOpcao     := 1 
    Local _nRadio	  := 1
    Local _aOpcRadio  := {;
						  "Todos" ,;
						  "NCM"   ,;
						  "PO"     ;
                        }
    Local nLargPanel  := 0

    Private _cHawb    := SW6->W6_HAWB 
    Private _cDesoper := ""



    // Cria o Painel

     
    // Define a dialog com tamanho pequeno (FROM, TO usam PIXEL)
    DEFINE MSDIALOG oDlg TITLE cTitulo FROM 0, 0 TO nPixelAlto, nPixelLarg PIXEL
    
    @ _nLinha	, _nCol SAY  "Operação"  OF oDlg PIXEL  
    @ _nLinha   , _nCol+25	MSGET _cOper F3 "SWX" PICTURE "@!"  SIZE 100,07 PIXEL OF oDlg      //SIZE 080,007	OF oDlg	PIXEL  F3 "SWX"
    _nLinha := _nLinha + 020 

    // @ Linha, Coluna RADIO oObjeto VAR variavel ITEMS "Opcao 1", "Opcao 2" SIZE ...  "Todos", "NCM", "PO"

    @ 30, 100 RADIO oRadio VAR _nOpcao ITEMS _aOpcRadio SIZE 60, 10 PIXEL 
    oRadio := tRadMenu():New(030, 100, _aOpcRadio,{|u| iif(PCount() > 0, nRadio:=u, nRadio)}, oDlg,,,,,,,, 290, 050,,,, .T.)

    //@ 30, 100 RADIOMENU oRadio VAR _nOpcao ITEMS _aOpcRadio SIZE 60, 10 OF oDlg PIXEL ;
    //ON CHANGE IIF(nRadio == 2, (oGet:Disable(), oGet:Refresh()), (oGet:Enable(), oGet:Refresh()))

    IF nRadio = 1
        _cHabil  := .F.
        _cHabil1 := .F. 
    ELSEIF nRadio = 2
        _cHabil1 := .F.	
    Endif

    @ _nLinha	, _nCol+000 SAY   "NCM" OF oDlg PIXEL  
	@ _nLinha   , _nCol+020 MSGET oNCM Var _cNCM  F3 "SYD1" VALID ExistCpo("SYD") SIZE 070,007 OF oDlg PIXEL WHEN _cHabil
    
    oNCM:Refresh()
    
    _nLinha := _nLinha + 017

    @ _nLinha	, _nCol+000 SAY   "PO" 		OF oDlg PIXEL   
	@ _nLinha   , _nCol+020 MSGET oPO Var _cPO  F3 "SW6PO" SIZE 070,007 OF oDlg PIXEL WHEN _cHabil1
  
    oPO:Refresh()

    // Adiciona botÃµes
    @ 080, 40 BUTTON oBtnOk PROMPT "Confirmar" SIZE 40, 15 OF oDlg ACTION ZEICF28A(nRadio) PIXEL
    @ 080, 100 BUTTON oBtnCanc PROMPT "Fechar" SIZE 40, 15 OF oDlg ACTION oDlg:End() PIXEL

    /*IF nRadio = 1
        oNCM:Disable()  
	Endif 

    IF nRadio = 1 .or. nRadio = 2
        oPO:Disable()  
    Endif*/ 
    
    // Ativa a dialog centralizada
    ACTIVATE MSDIALOG oDlg CENTERED
    
Return Nil


Static Function ZEICF28A(nRadio)
DbSelectArea (EIJ)
EIJ->(DbSetOrder(1))
EIJ->(DbSeek(FWxFilial("EIJ")+_cHawb))

    IF nRadio = 1

		While  EIJ->(!Eof()) .And.  EIJ_HAWB == _cHawb 
   
            RecLock("EIJ",.F.)
            EIJ->EIJ_OPERAC := _cOper
            EIJ->(MsUnlock())
  
            EIJ->(dbSkip())

		EndDo

    ELSEIF nRadio = 2

 		While  EIJ->(!Eof()) .And.  EIJ->EIJ_HAWB == _cHawb 

            IF _cNCM = EIJ->EIJ_TEC
   
                RecLock("EIJ",.F.)
                EIJ->EIJ_OPERAC := _cOper
                EIJ->(MsUnlock())

            ENDIF
  
            EIJ->(dbSkip())

		EndDo

    ELSEIF nRadio = 3

 		While  EIJ->(!Eof()) .And.  EIJ->EIJ_HAWB == _cHawb 

            IF _cPO = EIJ->EIJ_PO_NUM
   
                RecLock("EIJ",.F.)
                EIJ->EIJ_OPERAC := _cOper
                EIJ->(MsUnlock())

            ENDIF
  
            EIJ->(dbSkip())

		EndDo

    ENDIF

RETURN()
