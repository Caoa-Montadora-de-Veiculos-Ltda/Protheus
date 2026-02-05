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
Local _oRadio                                               As Object
//Local _oOper                                            As Obkect


Local _cTitulo      := "Selecione uma Opção"                As Character
Local _nPixelAlto   := 200                                  As Numeric        // Altura em Pixels        
Local _nPixelLarg   := 400                                  As Numeric        // Largura em Pixels
Local _nCol   	    := 002                                  As Numeric
Local _nLinha       := 015                                  As Numeric

//  Local oPanel                        
//Local _nOpcao       := 1                                    As Numeric
Local _aOpcRadio    := {}                                   As Array 
Local _nTanRad1                                             As Numeric
Local _nTanRad2                                             As Numeric
Local _nTanRad3                                             As Numeric
Local _nTanRad4                                             As Numeric

//Local nLargPanel  := 0
Local _cHawb      := SW6->W6_HAWB                           As Character              
Local _cNCM       := Space(TamSx3("YD_TEC")[1])             As Character
Local _cPO        := Space(TamSx3("W2_PO_NUM")[1])          As Character
Local _cOper      := Space(TamSx3("WZ_OPERACA")[1])         As Character    
Local _cDescOper  := Space(TamSx3("WZ_DESC")[1])            As Character

Local _oNCM                                                 As Object
Local _oSayNCM                                              As Object 
Local _oPO                                                  As Object
Local _oSayPO                                               As Object
Local _oOper                                                As Obkect

Private _nRadio                                             As Numeric

    _cHawb      := SW6->W6_HAWB
    _nRadio       := 1
    //Adicionar opções
    Aadd(_aOpcRadio, "Todos")
    Aadd(_aOpcRadio, "NCM")
    Aadd(_aOpcRadio, "PO")

    _nPixelAlto   := 200                                        // Altura em Pixels        
    _nPixelLarg   := 600                                        // Largura em Pixels
    _nCol   	  := 002                                 
    _nLinha       := 015                                 
       //_nTanRad1   := Len(_aOpcRadio)*30
    _nTanRad1   := _nLinha + 20
    _nTanRad2   := 05
    _nTanRad3   := 290
    _nTanRad4   := 050


    // Cria o Painel
   
    // Define a dialog com tamanho pequeno (FROM, TO usam PIXEL)
    DEFINE MSDIALOG _oDlg TITLE _cTitulo FROM 0, 0 TO _nPixelAlto, _nPixelLarg PIXEL
    
    @ _nLinha	, _nCol+50 SAY    "Operação"   SIZE 080, 020  OF _oDlg PIXEL  
    @ _nLinha   , _nCol+80 MSGET  _oOper       Var _cOper F3 "SWZ" PICTURE "@!"  VALID ZEICF28OPE(_cOper, @_cDescOper) SIZE 070, 010 PIXEL OF _oDlg      //SIZE 080,007	OF _oDlg	PIXEL  F3 "SWX"
    @ _nLinha   , _nCol+180 MSGET _oOperDesc   Var _cDescOper PICTURE "@!"  SIZE 070, 010 WHEN .F. PIXEL OF _oDlg      

    //    _cDesoper := Posicione("SWX", 1, FwFilial("SWX") + _cOper, "WX_DESC")

    _nLinha := _nLinha + 020 
    // @ Linha, Coluna RADIO oObjeto VAR variavel ITEMS "Opcao 1", "Opcao 2" SIZE ...  "Todos", "NCM", "PO"
    //@ _nLinha, _nTanRad1 RADIO _oRadio VAR _nOpcao ITEMS _aOpcRadio SIZE 60, 10 PIXEL 
    //iif(PCount() > 0, _nRadio:=u, _nRadio)
    _oRadio := tRadMenu():New(_nTanRad1, _nTanRad2, _aOpcRadio,{|u| iif(PCount() > 0, _nRadio:=u , _nRadio)}, _oDlg,,,,,,,, _nTanRad3, _nTanRad4,,,, .T.)
    //@ 30,100 RADIO _aOpcRadio VAR _nOpcao Object _oRadio
    _oRadio:bChange := {|| ChgCtrl( @_oDlg, @_oNCM, @_oSayNCM, @_oPO, @_oSayPO)}

    @ _nLinha	, _nCol+050 SAY _oSayNCM PROMPT "NCM" OF _oDlg PIXEL  
	@ _nLinha   , _nCol+080 MSGET _oNCM Var _cNCM  F3 "SYD1" VALID ZEICF28NCM(_cNCM) SIZE 070,010 WHEN _nRadio == 2 OF _oDlg PIXEL   
    
    //_nLinha := _nLinha + 015

    @ _nLinha	, _nCol+050 SAY _oSayPO PROMPT  "PO" 		OF _oDlg PIXEL   
	@ _nLinha   , _nCol+080 MSGET _oPO Var _cPO  F3 "SW6PO" SIZE 070,010  WHEN _nRadio == 3 OF _oDlg PIXEL 


    // Adiciona botÃµes
    @ 080, 40   BUTTON _oBtnOk   PROMPT "Confirmar"  SIZE 40, 15 OF _oDlg ACTION (ZEICF28Grv( _cHawb, _cOper, _cNCM, _cPO), _oDlg:End()) PIXEL
    @ 080, 100  BUTTON _oBtnCanc PROMPT "Fechar"     SIZE 40, 15 OF _oDlg ACTION _oDlg:End() PIXEL
   
    // Ativa a dialog centralizada
    ACTIVATE MSDIALOG _oDlg CENTERED
    
Return Nil


//Gravar 
Static Function ZEICF28Grv( _cHawb, _cOper, _cNCM, _cPO)
//Local _nReg := EIJ->(Recno())
Local _cAliasPesq   := GetNextAlias()           As Character
Local _cWhere       := ""                       As Character        
Local _nReg         := 0                        As Numeric

Begin Sequence 
    If !FWAlertYesNo( "Confirma a Atualização da CFOP", 'ZEICF028' )	
        Break 
    Endif 
    If _nRadio == 2  //NCM
		_cWhere := "AND EIJ.EIJ_TEC  	= '"+_cNCM+"' "
    ElseIf _nRadio == 3  //PO
		_cWhere := "AND EIJ.EIJ_PO_NUM  	= '"+_cPO+"' "
	Endif 
	_cWhere := "%"+_cWhere+"%"

	BeginSql Alias _cAliasPesq //Define o nome do alias temporario 
        %NoParser%
        SELECT  EIJ->.R_E_C_N_O_ AS NREGEIJ
        FROM    %Table:EIJ% EIJ   
        WHERE   EIJ.EIJ_FILIAL 	=  %XFilial:EIJ%
			AND EIJ.EIJ_HAWB    = %Exp:_cHawb%
            AND	EIJ.%notDel%
			%Exp:_cWhere%
	EndSql

    If (_cAliasPesq)->(Eof()) .And. (_cAliasPesq)->NREGEIJ == 0
        FWAlertInfo("Não localizado registros com AWB "+_cHawb+" na tabela EIJ !","INFO")
        Break 
    Endif     
    (_cAliasPesq)->(DbGotop())
    While (_cAliasPesq)->(!Eof())
        EIJ->(DbGoto((_cAliasPesq)->NREGEIJ))
        RecLock("EIJ",.F.)
        EIJ->EIJ_OPERAC     := _cOper
        EIJ->(MsUnlock())
        _nReg ++
        (_cAliasPesq)->(DbSkip())
    EndDo
    FWAlertInfo("Foram atualizado "+AllTrim(Str(_nReg))+" registro(s) referente  ao AWB "+_cHawb+" na tabela EIJ !","INFO")

End Sequence 
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return Nil


//Validar operação
Static Function ZEICF28OPE(_cOper, _cDescOper)
Local _lRet     := .F.      As Logical 

Default _cOper   := ""      

Begin Sequence 
    If Empty(_cOper)
        Break 
    Endif 
    SWZ->(DbSetOrder(2))    //WZ_FILIAL+WZ_OPERACA
    If !FwSeek(FWxFilial("SWZ")+_cOper)  
        FWAlertWarning("Operacao "+_cOper+" não cadastrada na tabela de operações !","ATENÇÃO")
        Break
    Endif 
    _cDescOper := SWZ->WZ_DESC 
    _lRet     := .T.   //Caso não tenha erro atualizar retorno
End Sequence    
Return _lRet 

//Validar Ncm
Static Function ZEICF28NCM(_cNCM)
Local _lRet     := .F.      As Logical 

Default _cNCM   := ""       

Begin Sequence 
    If Empty(_cNCM)
        Break 
    Endif 
    SYD->(DbSetOrder(1))        //YD_FILIAL+YD_TEC+YD_EX_NCM+YD_EX_NBM+YD_DESTAQU                                                                                                                 
    If !SYD->(DbSeek(FWxFilial("SYD")+_cNCM))
        FWAlertWarning("NCM "+_cNCM+" não cadastradO na tabela de Nomeclatura Mercosul !","ATENÇÃO")
    Endif    
    //ExistCpo("SYD")
    _lRet     := .T.   //Caso não tenha erro atualizar retorno
End Sequence    
Return _lRet 



//Gravar 
Static Function ZEICF28Vl1( _cHawb, _cOper, _cNCM, _cPO, _lRetorno)
//Local _nReg := EIJ->(Recno())
Local _cAliasPesq   := GetNextAlias()           As Character
Local _cWhere       := ""                       As Character        
Local _lRet         := .F.                      As Logical
Local _cMens        := ""                       As Character 
Local _aRet         := {}                       As Array

Default _lRetorno   := .T.

Begin Sequence 
    If _nRadio == 2  //NCM
		_cWhere := "AND EIJ.EIJ_TEC  	= '"+_cNCM+"' "
        _cMens  := "COM NCM "+_cNCM
    ElseIf _nRadio == 3  //PO
		_cWhere := "AND EIJ.EIJ_PO_NUM  	= '"+_cPO+"' "
        _cMens  := "COM PO "+_cNCM
	Endif 
	_cWhere := "%"+_cWhere+"%"

	BeginSql Alias _cAliasPesq //Define o nome do alias temporario 
        %NoParser%
        SELECT  EIJ->.R_E_C_N_O_ AS NREGEIJ
        FROM    %Table:EIJ% EIJ   
        WHERE   EIJ.EIJ_FILIAL 	=  %XFilial:EIJ%
			AND EIJ.EIJ_HAWB    = %Exp:_cHawb%
            AND	EIJ.%notDel%
			%Exp:_cWhere%
	EndSql

    If (_cAliasPesq)->(Eof()) .And. (_cAliasPesq)->NREGEIJ == 0
        FWAlertInfo("Não localizado registros para Operação "+_cOper+", ref. AWB "+_cHawb+" "+_cMens,"INFO")
        Break 
    Endif     
    If !_lRetorno
        _lRet := .T. 
       Break 
    Endif     
    
    (_cAliasPesq)->(DbGotop())
    While (_cAliasPesq)->(!Eof())
        AAdd(_aRet, (_cAliasPesq)->NREGEIJ)
        (_cAliasPesq)->(DbSkip())
    EndDo

End Sequence 
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _aRet


// Checar e atualizar se mostra ou não a opção
Static Function ChgCtrl( _oDlg, _oNCM, _oSayNCM, _oPO, _oSayPO )
Default _nOp := 1   
    If _nRadio == 1
        _oNcm:lVisibleControl       := .F.
        _oSayNCM:lVisibleControl    := .F.
        _oNcm:Disable()
        _oPO:lVisibleControl        := .F.
        _oSayPO:lVisibleControl     := .F.
        _oPO:Disable()

    ElseIf _nRadio == 2
        _oNcm:lVisibleControl       := .T.
        _oSayNCM:lVisibleControl    := .T.
        _oNcm:Enable()
        _oPO:lVisibleControl        := .F.
        _oSayPO:lVisibleControl     := .F.
        _oPO:Disable()

    ElseIf _nRadio == 3
        _oNcm:lVisibleControl       := .F.
        _oSayNCM:lVisibleControl    := .F.
        _oNcm:Disable()
        _oPO:lVisibleControl        := .T.
        _oSayPO:lVisibleControl     := .T.
        _oPO:Enable()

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
