#Include 'Protheus.ch'
#Include "TOTVS.CH"
#Include "FONT.CH"
#Include "TopConn.ch"
#Include 'FWEditPanel.ch'
#include "apwizard.ch"
#Include "fw-tlpp-object.th"

/*/{Protheus.doc} SmallDlg
Exemplo de tela pequena (popup) em ADVPL
@author  Terminal de Informacao
@since   20/06/2024
/*/
User Function ZEICF028()
Local _oDlg                                                 As Object 
Local _oBtnOk                                               As Object
Local _oBtnCanc                                             As Object
//Local _oNCM                                             As Object
//Local _oSayNCM                                          As Object 
//Local _oPO                                              As Object
//Local _oSayPO                                           As Object
Local _oRadio                                               As Object
//Local _oOper                                            As Obkect


Local _cTitulo      := "Selecione uma Opção"                As Character
Local _nPixelAlto   := 200                                  As Numeric        // Altura em Pixels        
Local _nPixelLarg   := 400                                  As Numeric        // Largura em Pixels
Local _nCol   	    := 002                                  As Numeric
Local _nLinha       := 010                                  As Numeric
//Local _cOper        := Space(36)                        As Character    
//Local _cNCM         := Space(TamSx3("YD_TEC")[1])       As Character
//Local _cPO          := Space(TamSx3("W2_PO_NUM")[1])    As Character

Local _nRadio       := 1                                    As Numeric
//  Local oPanel                        
//Local _nOpcao       := 1                                    As Numeric
Local _aOpcRadio    := {}                                   As Array 
Local _nTanRad1                                             As Numeric
Local _nTanRad2                                             As Numeric
Local _nTanRad3                                             As Numeric
Local _nTanRad4                                             As Numeric

//Local nLargPanel  := 0
Private _cHawb      := SW6->W6_HAWB                         As Character              
Private _cDesoper   := ""                                   As Character
Private _cNCM       := Space(TamSx3("YD_TEC")[1])           As Character
Private _cPO        := Space(TamSx3("W2_PO_NUM")[1])        As Character
Private _cOper      := Space(36)                            As Character    

Private _oNCM                                               As Object
Private _oSayNCM                                            As Object 
Private _oPO                                                As Object
Private _oSayPO                                             As Object
Private _oOper                                              As Obkect

    _nRadio       := 1
    //Adicionar opções
    Aadd(_aOpcRadio, "Todos")
    Aadd(_aOpcRadio, "NCM")
    Aadd(_aOpcRadio, "PO")

    //_nTanRad1   := Len(_aOpcRadio)*30
    _nTanRad1   := _nLinha + 20
    _nTanRad2   := 05
    _nTanRad3   := 290
    _nTanRad4   := 050

    // Cria o Painel
   
    // Define a dialog com tamanho pequeno (FROM, TO usam PIXEL)
    DEFINE MSDIALOG _oDlg TITLE _cTitulo FROM 0, 0 TO _nPixelAlto, _nPixelLarg PIXEL
    
    @ _nLinha	, _nCol+50  SAY  "Operação"  OF _oDlg PIXEL  
    @ _nLinha   , _nCol+80	MSGET _oOper Var _cOper F3 "SWX" PICTURE "@!"  SIZE 070, 010 PIXEL OF _oDlg      //SIZE 080,007	OF _oDlg	PIXEL  F3 "SWX"
    //    _cDesoper := Posicione("SWX", 1, FwFilial("SWX") + _cOper, "WX_DESC")

    _nLinha := _nLinha + 020 
    // @ Linha, Coluna RADIO oObjeto VAR variavel ITEMS "Opcao 1", "Opcao 2" SIZE ...  "Todos", "NCM", "PO"
    //@ _nLinha, _nTanRad1 RADIO _oRadio VAR _nOpcao ITEMS _aOpcRadio SIZE 60, 10 PIXEL 
    //iif(PCount() > 0, _nRadio:=u, _nRadio)
    _oRadio := tRadMenu():New(_nTanRad1, _nTanRad2, _aOpcRadio,{|u| iif(PCount() > 0, _nRadio:=u , _nRadio)}, _oDlg,,,,,,,, _nTanRad3, _nTanRad4,,,, .T.)
    //@ 30,100 RADIO _aOpcRadio VAR _nOpcao Object _oRadio
    _oRadio:bChange := {|| ChgCtrl(_nRadio, @_oDlg, @_oNCM, @_oSayNCM, @_oPO, @_oSayPO)}

    @ _nLinha	, _nCol+050 SAY _oSayNCM PROMPT "NCM" OF _oDlg PIXEL  
	@ _nLinha   , _nCol+080 MSGET _oNCM Var _cNCM  F3 "SYD1" VALID ZEICF28AV1(_cNCM) SIZE 070,010 WHEN _nRadio == 2 OF _oDlg PIXEL   
    
    //_nLinha := _nLinha + 015

    @ _nLinha	, _nCol+050 SAY _oSayPO PROMPT  "PO" 		OF _oDlg PIXEL   
	@ _nLinha   , _nCol+080 MSGET _oPO Var _cPO  F3 "SW6PO" SIZE 070,010 WHEN _nRadio == 2 OF _oDlg PIXEL 


    // Adiciona botÃµes
    @ 080, 40   BUTTON _oBtnOk   PROMPT "Confirmar"  SIZE 40, 15 OF _oDlg ACTION (ZEICF28A(_nRadio), _oDlg:End()) PIXEL
    @ 080, 100  BUTTON _oBtnCanc PROMPT "Fechar"     SIZE 40, 15 OF _oDlg ACTION _oDlg:End() PIXEL

    /*IF _nRadio = 1
        oNCM:Disable()  
	Endif 

    IF _nRadio = 1 .or. _nRadio = 2
        oPO:Disable()  
    Endif*/ 
    
    // Ativa a dialog centralizada
    ACTIVATE MSDIALOG _oDlg CENTERED
    
Return Nil


Static Function ZEICF28A(_nRadio)
    DbSelectArea (EIJ)
    EIJ->(DbSetOrder(1))
    EIJ->(DbSeek(FWxFilial("EIJ")+_cHawb))
    IF _nRadio = 1
		While  EIJ->(!Eof()) .And.  EIJ_HAWB == _cHawb 
            RecLock("EIJ",.F.)
            EIJ->EIJ_OPERAC := _cOper
            EIJ->(MsUnlock())
            EIJ->(dbSkip())
		EndDo
    ELSEIF _nRadio = 2
 		While  EIJ->(!Eof()) .And.  EIJ->EIJ_HAWB == _cHawb 
            IF _cNCM = EIJ->EIJ_TEC
                RecLock("EIJ",.F.)
                EIJ->EIJ_OPERAC := _cOper
                EIJ->(MsUnlock())
            ENDIF
            EIJ->(dbSkip())
		EndDo
    ELSEIF _nRadio = 3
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

//Validar Ncm
Static Function ZEICF28AV1(_cVar)
Local _lRet := .T. 
Default _cVar := ""   
 
    If !Empty(_cVar)
        //ExistCpo("SYD")
    Endif 
Return _lRet 

Static Function ChgCtrl( _nOp, _oDlg, _oNCM, _oSayNCM, _oPO, _oSayPO )
Default _nOp := 1   
    If _nOp == 1
        _oNcm:lVisibleControl       := .F.
        _oSayNCM:lVisibleControl    := .F.
        _oPO:lVisibleControl        := .F.
        _oSayPO:lVisibleControl     := .F.
    ElseIf _nOp == 2
        _oNcm:lVisibleControl       := .T.
        _oSayNCM:lVisibleControl    := .T.
        _oPO:lVisibleControl        := .F.
        _oSayPO:lVisibleControl     := .F.
    ElseIf _nOp == 3
        _oNcm:lVisibleControl       := .F.
        _oSayNCM:lVisibleControl    := .F.
        _oPO:lVisibleControl        := .T.
        _oSayPO:lVisibleControl     := .T.
    Endif 
Return Nil


/*
anRow	Numérico, opcional. Coordenada vertical em pixels ou caracteres.
anCol	Numérico, opcional. Coordenada horizontal em pixels ou caracteres.
aacItems	
Array de caracteres, opcional. Lista de opções.

abSetGet
Bloco de código, opcional. Bloco de código no formato {|u| if( Pcount( )>0, <var>:= u, <var> ) } que o controle utiliza para atualizar a variável <var>. <var> deve ser tipo  numérico.

aoWnd

Objeto, opcional. Janela ou controle onde o controle será criado.

aPar6

Reservado.

abChange

Bloco de código, opcional. Executado quando o item selecionado é alterado.

anClrText

Numérico, opcional. Cor do texto do controle

anClrPan

Numérico, opcional. Cor de fundo do controle.

cPar10

Reservado.

lPar11

Reservado.

abWhen

Bloco de código, opcional. Executado quando mudança de foco de entrada de dados está sendo efetuada na janela onde o controle foi criado. O bloco deve retornar .T. para que o controle permaneça habilitado, ou .F. se não.

anWidth

Numérico, opcional. Largura do controle em pixels.

anHeight

Numérico, opcional. Altura do controle em pixels.

abValid	
Bloco de código, opcional. Executado quando o conteúdo do controle deva ser validado, retornando .T. se o conteúdo for válido, e .F. quando inválido.

lPar16

Reservado.

Lpar17	
Reservado.

alPixel

Lógico, opcional. Se .T. as coordenadas informadas são em p
*/
