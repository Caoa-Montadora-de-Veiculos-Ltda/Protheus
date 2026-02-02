#INCLUDE "FWMVCDEF.CH"
#INCLUDE "DBINFO.CH"
#INCLUDE "FWBROWSE.CH"
#Include "TBIConn.ch" 
#Include "Colors.ch"
#Include "RPTDef.ch"
#Include "FWPrintSetup.ch"
#INCLUDE "TOTVS.CH"
#INCLUDE "SHELL.CH"

#define CRLF chr(13) + chr(10)  

Static _oMark		As Object
Static _oDlgMark	As Object
Static _oCheckCli	As Object
Static _oCheckTra	As Object
Static _oCheckAll	As Object
Static _oCheckPDF	As Object
Static _oCheckXML	As Object
Static _oPanelUp
Static _oTela
Static _oPanelDown

Static _lCheckCli   AS Logical
Static _lCheckTra 	AS Logical
Static _lCheckAll	AS Logical
Static _lCheckPDF	AS Logical
Static _lCheckXML	AS Logical

Static _cCheckCli   := "N"
Static _cCheckTra 	:= "N"
Static _cCheckAll	:= "N"
Static _cCheckPDF	:= "N"
Static _cCheckXML	:= "N"

Static _aCboValor   := {"S=Sim","N=NÃ£o"}

/*/{Protheus.doc} ZFISF009
Gerar arquivo DANFE e XML
@param  	
@author 	DAC - Denilso
@version  	P12.1.25
@since  	01/02/2024
@return  	NIL
@obs
@project    GAP117.-.Exportacao.da.Danfe.e.XML.individualmente
@history    GAP306 - Leitura de CSV p o Fiscal baixar DANFES ou XML das nfs 
					 DAC 29/11/2024 Implementado leitura arquivo CSV para seleÃ§Ã£o de notas   
/*/
User Function ZEICF027()
Local _cIdCab
Local _cIdGrid
//Local _lMarcar     	:= .F.
//Local _oPanelUp
//Local _oTela
//Local _oPanelDown
Local _oGroup
Local _oFnt10    	:= TFont():New("Courier New",10,0)
Local _aAdvSize		:= {}
Local _aInfoAdvSize	:= {}
Local _aObjSize		:= {}
Local _aObjCoords	:= {}
Local _aArea 		:= GetArea()
Local _aRotina   	:= {}
Local _cOper        := ""
Local _cNCM         := ""
Local _cPO          := ""
Local oNCM
Local oPO
Local oRadio
Local nRadio	    :=	1
Local aOpcRadio	    := {;
						  "Todos" ,;
						  "NCM"   ,;
						  "PO"     ;
                        }
Private _cDesoper   := ""

	_lCheckCli	:= .F.
	_lCheckTra 	:= .F.
	_lCheckAll	:= .F.
	_lCheckPDF	:= .F.
	_lCheckXML	:= .F.
	_lTodos     := .F.

	DbSelectArea("SF2")
	//_aColsMark:= fMntColsMark()

	If Type("aRotina") == "A"	
 		_aRotina   	:= aRotina
	Endif	
	aRotina := MenuDef()
	_aAdvSize		:= MsAdvSize( .F.,.F.,1400)
	//_aAdvSize		:= MsAdvSize( )
	_aInfoAdvSize	:= { _aAdvSize[1] , _aAdvSize[2] , _aAdvSize[3] , _aAdvSize[4] , 5 , 15 }
	aAdd( _aObjCoords , { 000 , 000 , .T. , .T. } )
	_aObjSize		:= MsObjSize( _aInfoAdvSize , _aObjCoords )
	
	Define MsDialog _oDlgMark From _aAdvSize[7],0 to _aAdvSize[6],_aAdvSize[5] Title "Informar CFOP em Lote." Pixel  

	// Cria o conteiner onde ser? colocados os paineis
	_oTela     	:= FWFormContainer():New( _oDlgMark )
	_cIdCab	  	:= _oTela:CreateHorizontalBox( 30 )  //25
	_cIdGrid   	:= _oTela:CreateHorizontalBox( 70 )

	//oRadio1 := tRadMenu():New(010, 010, aOpcRadio,{|u| iif(PCount() > 0, nRadio:=u, nRadio)}, _oDlgMark,,,,,,,, 290, 050,,,, .T.)
	//oBotao2 := tButton():New(070, 030, "Confirmar",_oDlgMark, {|| zOpc(nRadio), _oDlgMark:End()}, 050, 011,,,, .T.)
	//oBotao1 := tButton():New(070, 120, "Fechar"   ,_oDlgMark, {|| _oDlgMark:End()}			  , 050, 011,,,, .T.)

    
	//TButton():New( 030,100,"&Ok"       , _oDlgMark, {|| lOk := .T.  ,_oDlgMark:End() }, 38, 14,,, .F., .t., .F.,, .F.,,, .F. ) 
	//TButton():New( 030,140,"&Cancelar" , _oDlgMark, {|| lOk := .F. , _oDlgMark:End() }, 38, 14,,, .F., .t., .F.,, .F.,,, .F. ) 

    //objeto1 - usando a classe TButton
    nObjLinha := 35
    nObjColun := 10
    nObjLargu := 100
    nObjAltur := 15
    oBtnObj1  := TButton():New(nObjLinha, nObjColun, cBtnObj1, oDialogPvt, bBtnObj1, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)
    oBtnObj1:SetCSS("TButton { font: bold;     background-color: qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #3DAFCC, stop: 1 #0D9CBF);    color: #FFFFFF;     border-width: 1px;     border-style: solid;     border-radius: 3px;     border-color: #369CB5; }TButton:focus {    padding:0px; outline-width:1px; outline-style:solid; outline-color: #51DAFC; outline-radius:3px; border-color:#369CB5;}TButton:hover {    color: #FFFFFF;     background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #3DAFCC, stop: 1 #1188A6);    border-width: 1px;     border-style: solid;     border-radius: 3px;     border-color: #369CB5; }TButton:pressed {    color: #FFF;     background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #1188A6, stop: 1 #3DAFCC);    border-width: 1px;     border-style: solid;     border-radius: 3px;     border-color: #369CB5; }TButton:disabled {    color: #FFFFFF;     background-color: #4CA0B5; }")
 


	_oTela:Activate( _oDlgMark, .F. )

	//Cria os paineis onde serao colocados os browses
	_oPanelUp  	:= _oTela:GeTPanel( _cIdCab )
	_oPanelDown	:= _oTela:GeTPanel( _cIdGrid )
 	
	_nLinha 	:= _aObjSize[1,2]
	_nCol   	:= 100
	_nLinha2 	:= _aObjSize[1,4] //*0.62
	//@ 0 , _nLinha	GROUP _oGroup TO _nCol,_nLinha2  LABEL OemToAnsi("Parametros") OF _oPanelUp PIXEL	
	
	_nLinha := _aObjSize[1,1]*0.2
	_nCol   := _aObjSize[1,2] + 10 

	_nLinha += 20 

	@ _nLinha	, _nCol+10 SAY   OemToAnsi("Operação") SIZE 038,007 	OF _oPanelUp PIXEL  
	@ _nLinha   , _nCol+60	MSGET _cOper SIZE 050,007	OF _oPanelUp  	PIXEL WHEN .T. VALID ZFISPOVld( _cOper )  F3 "SWX"
	@ _nLinha	, _nCol+200 SAY   OemToAnsi("NCM") SIZE 0100,007 		OF _oPanelUp PIXEL  
	@ _nLinha   , _nCol+240 MSGET oNCM Var _cNCM  F3 "SYD1" VALID ExistCpo("SYD") SIZE 050,007 OF _oPanelUp PIXEL
    @ _nLinha	, _nCol+400 SAY   OemToAnsi("PO") SIZE 0100,007 		OF _oPanelUp PIXEL   
	@ _nLinha   , _nCol+440 MSGET oPO Var _cPO  F3 "SW6PO" SIZE 050,007 OF _oPanelUp PIXEL

	//@ _nLinha   , _nCol+340	MSGET _cNCM SIZE 050,007	OF _oPanelUp  	PIXEL WHEN .T. VALID ZFISNCMVld( _cNCM )  F3 "SYD1"
	//@ _nLinha   , _nCol+340	MSGET _cPO SIZE 050,007	OF _oPanelUp  	PIXEL WHEN .T. VALID ZFISPOVld( _cPO )  F3 "SW6PO"	
	//_oCboPDF := TComboBox():New(_nLinha+6, _nCol+400, bSETGET(_cCheckXML), _aCboValor, 040, 007, _oPanelUp,, {|| _lCheckXML := (_cCheckXML = "S")}, /*bValid*/, /*nClrText*/, /*nClrBack*/, .T.,)

	_nLin1 := _nLinha+6
	_nLin2 := _nCol+240
	_nLinha += 20  


	ACTIVATE MSDIALOG _oDlgMark CENTERED
	
//Voltar menu anterior
If Len(_aRotina) > 0
	aRotina := _aRotina
Endif
RestArea(_aArea)

Return Nil


/*/{Protheus.doc} zOpc
Define qual relatorio vai ser executado conforme selecao do usuario
@type function
@version 1.00
@author Desconhecido
@since 00/00/0000
@param nRadio, numeric, Opcao selecionada
/*/
Static Function zOpc(nRadio)
   Do Case
        Case nRadOpc == 1 //--Todos
            FWMsgRun( ,{|| RTODOS() } ,"Carregando todos cfops !" ,"Por favor aguarde...")
        Case nRadOpc == 2 //--NCM
            FWMsgRun( ,{|| RNCM() } ,"Carregando cfops por NCM !" ,"Por favor aguarde...")
        Case nRadOpc == 3 //--PO
            FWMsgRun( ,{|| RPO() } ,"Carregando Carregando cfops por PO !" ,"Por favor aguarde...")
    EndCase
Return()


/*/{Protheus.doc} ZFISF009Filtro
Executa Filtro
@since 		
@version 	1.0
@Obs
@History	GAP306 - Leitura de CSV p o Fiscal baixar DANFES ou XML das nfs 
					 DAC - 30/11/2024 
/*/
Static Function ZFISF009Filtro(_oSay)
Local _cFiltro 	:= ""
Local _aNumNfe	:= {} 
Local _nPos
Local _cWhere

	DbSelectAre("SF2")
	_cFiltro  +=  " 	F2_FILIAL = '"+xFilial('SF2')+"'"

	//GAP306 - Leitura de CSV p o Fiscal baixar DANFES ou XML das nfs
	If Empty(_cArqCSV) //somente colocar outros parametro se nÃ£o informado o numero da nfesefaz
		If ! Empty(_cNotaAte)
			_cFiltro  +=  "	AND F2_DOC BETWEEN '" + _cNotaDe + "' AND '" + _cNotaAte + "' "+ CRLF 
		Endif
		If !Empty(_cCodCli) .And. Empty(_cCNPJCli)
			_cFiltro  +=  "	AND F2_CLIENTE = '" + _cCodCli + "' "+ CRLF 
			If !Empty(_cLojaCli)
				_cFiltro  +=  "	AND F2_LOJA = '" + _cLojaCli + "' "+ CRLF 
			Endif 
		Endif
		If !Empty(_cCNPJCli)
			SA1->(DbSetOrder(3))
			If SA1->(DbSeek(FWxFilial("SA1")+_cCNPJCli))
				_cFiltro  +=  "	AND F2_CLIENTE = '" + SA1->A1_COD + "' AND F2_LOJA = '"+SA1->A1_LOJA+"' "+ CRLF 
			Endif 
		Endif

		If !Empty(_dDataFim)
			_cFiltro  +=  "	AND F2_EMISSAO BETWEEN '" + DtoS(_dDataIni) + "' AND   '"+DtoS(_dDataFim)+"' "+ CRLF 
		Endif
	Else 
		//GAP306 - Leitura de CSV p o Fiscal baixar DANFES ou XML das nfs
		_aNumNfe := ZFISF09Ler(AllTrim(_cArqCSV))
		If Len(_aNumNfe) == 0
			_cArqCSV := Space(_nTamArqCSV)
			_cFiltro := ""
		Else 
			_cWhere  := " AND ( "
			For _nPos := 1 To Len(_aNumNfe)
				_cWhere  +=  " F2_CHVNFE = '" + AllTrim(_aNumNfe[_nPos,1]) + "' "+If(_nPos >= Len(_aNumNfe)," )"," OR ")+ CRLF 
			Next
			_cFiltro  += _cWhere
		Endif 
	Endif	
	If !Empty(_cFiltro)
		_oMark:SetFilterDefault("@"+_cFiltro)
	    _oMark:Refresh(.T.)
	Endif	

Return _cFiltro


//Validação CFOP
Static Function ZFIS09OPERVld(_cOper)
Local _lRet 	:= .T.

	If ValType(_cOper) == "C" .And. !Empty(_cOper)
        _cDesoper := Posicione("SWX", 1, FwFilial("SWX") + _cOper, "WX_DESC")
	Endif

	If !_lRet
		MsgInfo("CFOP não localizado !", "Atenção")
	Endif 

Return _lRet 


//Validação NCM
Static Function ZFISNCMVld(_cNCM)
Local _lRet 	:= .T.

	If ValType(_cNCM) == "C" .And. !Empty(_cNCM)
        _cNCM := Posicione("SYD", 1, FwFilial("SYD") + _cNCM, "YD_TEC")
	Endif

	If !_lRet
		MsgInfo("NCM não localizado !", "Atenção")
	Endif 

Return _lRet 


//Validação NCM
Static Function ZFISPOVld(_cPO)
Local _lRet 	:= .T.

	If ValType(_cPO) == "C" .And. !Empty(_cPO)
        _cPO := Posicione("SYD", 1, FwFilial("SYD") + _cPO, "W6_PONUM")
	Endif

	If !_lRet
		MsgInfo("PO não localizado !", "Atenção")
	Endif 

Return _lRet 


/*/{Protheus.doc} ZFISF09VCTEmail
Menudef
@since 
@version 1.0
@Obs
@History
/*/
Static Function MenuDef()
Local _aRotina := {} 
Return _aRotina
