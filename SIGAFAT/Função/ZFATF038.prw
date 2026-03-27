#Include "Protheus.Ch"
#Include "Totvs.Ch"
#include 'parmtype.ch'
#include "TBICONN.CH"
#include 'TOPCONN.CH'
#Include 'FWMVCDEF.CH'
#INCLUDE "DBINFO.CH"
#INCLUDE "FWBROWSE.CH"
#Include "Colors.ch"
#Include "RPTDef.ch"
#Include "FWPrintSetup.ch"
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

/*Static _lCheckCli   AS Logical
Static _lCheckTra 	AS Logical
Static _lCheckAll	AS Logical
Static _lCheckPDF	AS Logical
Static _lCheckXML	AS Logical

Static _cCheckCli   := "N"
Static _cCheckTra 	:= "N"
Static _cCheckAll	:= "N"
Static _cCheckPDF	:= "N"
Static _cCheckXML	:= "N"*/

Static _dDataIni	:= CtoD(Space(08))
Static _dDataFim 	:= Date()
Static _nTamArqCSV	:= 100
Static _cNotaDe	 	:= Space(Len(SF2->F2_DOC))
Static _cNotaAte 	:= Space(Len(SF2->F2_DOC))
Static _cCodCli  	:= Space(Len(SF2->F2_CLIENTE))
Static _cLojaCli 	:= Space(Len(SF2->F2_LOJA))
Static _cCNPJCli 	:= Space(Len(SA1->A1_CGC))
Static _cArqCSV		:= Space(_nTamArqCSV)

Static _cEmailEsp	:= Space(200)
Static _aMsgPrcEmail:= {}
Static _aCboValor   := {"S=Sim","N=Não"}

/*/{Protheus.doc} ZFATF038
    Monitor de Notas Fiscais - Projeto Floor Plan - CAOA
    @type user function
    @author Victor Gisoldi Matos
    @since 06/03/2025
    @version 1.0
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example        
    @see Manual técnico Floor Plan
/*/
User Function ZFATF038()

Local _cGrpMot	:= AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))	As Character
//Local _oSay

Static cTitulo := "Monitor de Notas Fiscais - Floor Plan"
Static oBrowse := Nil

// popular tabela ZB1 com as notas
Begin Sequence

	If !(FwxFilial("ZB1") $ _cGrpMot) // Verifica se o grupo de motivo é referente a Anápolis

		FWAlertWarning("Filial não autorizada para essa rotina","ZFATF038")
		Break
		
	EndIf

	DbSelectarea("ZB1")
	ZB1->(DbSetOrder(1))

    oBrowse := FWMBrowse():New()
    oBrowse:SetAlias("ZB1")
    oBrowse:SetDescription(cTitulo)
	oBrowse:DisableDetails()
	oBrowse:SetAmbiente(.F.)
	oBrowse:SetWalkThru(.F.)
    oBrowse:ForceQuitButton()    
 
	oBrowse:AddButton("Enviar SAFRA"  	, { || FwMsgRun(,{ | _oSay | SelNotas( /*@_oSay*/ ) } , "Processando Curva ABC", "Aguarde...")  },,,, .F., 2 )  

	oBrowse:Refresh(.T.)
    oBrowse:Activate()

End Sequence

Return

/*/{Protheus.doc} SelNotas
	Busca NFs a serem selecionadas
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 24/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function SelNotas()

Local _cIdCab
Local _cIdGrid
Local _oGroup
Local _oFnt10    	:= TFont():New("Courier New",10,0)
Local _aAdvSize		:= {}
Local _aInfoAdvSize	:= {}
Local _aObjSize		:= {}
Local _aObjCoords	:= {}
Local _aArea 		:= GetArea()
Local _aRotina   	:= {}
Local _aColumns
Local _aCampos
Local cFiltro		:= ""

//_lCheckCli	:= .F.
//_lCheckTra 	:= .F.
//_lCheckAll	:= .F.
//_lCheckPDF	:= .F.
//_lCheckXML	:= .F.
//_lTodos     := .F.

DbSelectArea("SF2")

If Type("aRotina") == "A"	

	_aRotina   	:= aRotina

Endif	

aRotina := {}
_aAdvSize		:= MsAdvSize( )
_aInfoAdvSize	:= { _aAdvSize[1] , _aAdvSize[2] , _aAdvSize[3] , _aAdvSize[4] , 5 , 15 }
aAdd( _aObjCoords , { 000 , 000 , .T. , .T. } )
_aObjSize		:= MsObjSize( _aInfoAdvSize , _aObjCoords )
	
Define MsDialog _oDlgMark From _aAdvSize[7],0 to _aAdvSize[6],_aAdvSize[5] Title "Seleção de Notas Fiscais a Transmitir" Pixel  

// Cria o conteiner onde serao colocados os paineis
_oTela     	:= FWFormContainer():New( _oDlgMark )
_cIdCab	  	:= _oTela:CreateHorizontalBox( 25 )
_cIdGrid   	:= _oTela:CreateHorizontalBox( 70 )

_oTela:Activate( _oDlgMark, .F. )

//Cria os paineis onde serao colocados os browses
_oPanelUp  	:= _oTela:GeTPanel( _cIdCab )
_oPanelDown	:= _oTela:GeTPanel( _cIdGrid )
 	
_nLinha 	:= _aObjSize[1,2]
_nCol   	:= 70
_nLinha2 	:= _aObjSize[1,4]
@ 0 , _nLinha	GROUP _oGroup TO _nCol,_nLinha2  LABEL OemToAnsi("Parametros Pesquisa") OF _oPanelUp PIXEL	
	
_nLinha := _aObjSize[1,1]*0.2
_nCol   := _aObjSize[1,2] + 10  

@ _nLinha	, _nCol+1 	SAY   OemToAnsi("Emissão De") SIZE 038,007 		OF _oPanelUp PIXEL
@ _nLinha+6	, _nCol+1 	MSGET _dDataIni SIZE 040,007	OF _oPanelUp 		PIXEL WHEN .T. VALID .T.
@ _nLinha	, _nCol+80 	SAY   OemToAnsi("Emissão Até") SIZE 038,007 			OF _oPanelUp PIXEL
@ _nLinha+6	, _nCol+80	MSGET _dDataFim SIZE 040,007	OF _oPanelUp  		PIXEL WHEN .T. VALID !Empty(_dDataFim) .And. _dDataFim >= _dDataIni
@ _nLinha	, _nCol+160 SAY   OemToAnsi("Nota Fiscal De") SIZE 038,007 		OF _oPanelUp PIXEL
@ _nLinha+6	, _nCol+160 MSGET _cNotaDe SIZE 010,007		OF _oPanelUp F3 'SF2' PIXEL WHEN .T. VALID .T.
@ _nLinha	, _nCol+240 SAY   OemToAnsi("Nota Fiscal Até") SIZE 038,007 	OF _oPanelUp PIXEL
@ _nLinha+6	, _nCol+240	MSGET _cNotaAte SIZE 010,007	OF _oPanelUp F3 'SF2' PIXEL WHEN .T. VALID .T.

_nLinha += 20
@ _nLinha	, _nCol+1 	SAY   OemToAnsi("Cod. Cliente") SIZE 038,007 	OF _oPanelUp PIXEL
@ _nLinha+6 , _nCol+1	MSGET _cCodCli SIZE 050,007	OF _oPanelUp  	F3 'SA1'	PIXEL WHEN .T. VALID ValidCli(_cCodCli)
//@ _nLinha	, _nCol+80 	SAY   OemToAnsi("Loja Cliente") SIZE 038,007 	OF _oPanelUp PIXEL
//@ _nLinha+6 , _nCol+80	MSGET _cLojaCli SIZE 050,007	OF _oPanelUp  				PIXEL WHEN .T. VALID ValidCli(_cCodCli, _cLojaCli)
@ _nLinha	, _nCol+80 SAY   OemToAnsi("Grupo Economico") SIZE 038,007 	OF _oPanelUp PIXEL
@ _nLinha+6 , _nCol+80	MSGET _cCNPJCli SIZE 050,007	OF _oPanelUp F3 'SA1CGC'	PIXEL WHEN .T. VALID ValidCli(/*_cCodCli*/, _cCNPJCli)

_nLin1 := _nLinha+6
_nLin2 := _nCol+240

//Preparar visualização de colunas   
_aColumns := {}
_aCampos  := {}

Aadd(_aCampos,{"F2_DOC"     , PesqPict("SF2","F2_DOC")}  ) 
Aadd(_aCampos,{"F2_SERIE"   , PesqPict("SF2","F2_SERIE")} )  
Aadd(_aCampos,{"F2_CLIENTE" , PesqPict("SF2","F2_CLIENTE")} )  
Aadd(_aCampos,{"F2_LOJA"    , PesqPict("SF2","F2_LOJA")} )  
Aadd(_aCampos,{"F2_EMISSAO" , PesqPict("SF2","F2_EMISSAO")} )  
Aadd(_aCampos,{"F2_EST"     , PesqPict("SF2","F2_EST")} )  
aEval(_aCampos, { |e| Aadd(_aColumns, { Posicione('SX3', 2, AllTrim(e[1]), 'X3Titulo()'), e[1], SX3->X3_TIPO, SX3->X3_TAMANHO, SX3->X3_DECIMAL,e[2]} ) } )

_oMark := FWMarkBrowse():New()
_oMark:SetAlias( "SF2" )
_oMark:SetFields(_aColumns)
_oMark:SetFontBrowse(_oFnt10) 
_oMark:SetDescription("Selecionar Notas ")  
// Filtra somente notas autorizadas na SEFAZ
cFiltro  +=  " 	F2_FILIAL = '"+xFilial('SF2')+"' AND F2_FIMP = 'S' "
_oMark:SetFilterDefault("@"+cFiltro)
//Indica o container onde sera criado o browse
_oMark:SetOwner(_oPanelDown)
//Indicador do campo que sofrerá o checklist
_oMark:SetFieldMark( 'F2_OK' )
//Cria botão sair caso não esteja previsto  
_oMark:ForceQuitButton()                  
_oMark:SetMenuDef( 'ZFATF038' )

// CRIAR LEGENDA PARA O CAMPO F2_XFLOORP COM STATUS DE "TRANSMITIDOS" OU "NÃO TRANSMITIDOS" PARA O FLOOR PLAN
_oMark:AddLegend( "F2_FIMP==' ' .AND. AllTrim(F2_ESPECIE)=='SPED'"  , "DISABLE" , OemToAnsi("NF não transmitida")  )  
_oMark:AddLegend( "F2_FIMP=='S'"                                    , "ENABLE"  , OemToAnsi("NF Autorizada")  )  
_oMark:AddLegend( "F2_FIMP=='T'"                                    , "BR_AZUL" , OemToAnsi("NF Transmitida")  )  
_oMark:AddLegend( "F2_FIMP=='D'"                                    , "BR_CINZA" , OemToAnsi("NF Uso Denegado")  )  
_oMark:AddLegend( "F2_FIMP=='N'"                                    , "BR_PRETO" , OemToAnsi("NF nao autorizada")  )  

_oMark:AddButton("Envia Docto" 	    , { || FwMsgRun(,{ | _oSay | If(EnviaArquivos( @_oSay), _oDlgMark:End(),_oMark:Refresh(.T.)) }    , "Processando Arquivo "       , "Aguarde...")  },,,, .F., 2 )  
_oMark:AddButton("Sel Parametros"	, { || FwMsgRun(,{ | _oSay | AtuFiltro( @_oSay), _oMark:Refresh(.T.) } , "Processando Arquivo "       , "Aguarde...")  },,,, .F., 2 )  

_oMark:DisableReport()
_oMark:SetInvert(.F.)
//_oMark:SetValid({||ZFISF09MRK()})
_oMark:Activate()
//_oMark:oBrowse:SetFocus() //Seta o foco na grade

ACTIVATE MSDIALOG _oDlgMark CENTERED
	
//Voltar menu anterior
If Len(_aRotina) > 0

	aRotina := _aRotina

Endif

RestArea(_aArea)

Return Nil

/*/{Protheus.doc} AtuFiltro
	Atualiza o MarkBrowse conforme filtro
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 27/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function AtuFiltro(_oSay)

Local _cFiltro 	:= ""

DbSelectArea("SF2")

_cFiltro  +=  " 	F2_FILIAL = '"+xFilial('SF2')+"'"
_cFiltro  +=  " 	AND F2_FIMP = 'S' " // Trazer somente notas Autorizadas na SEFAZ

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

If !Empty(_cFiltro)

	_oMark:SetFilterDefault("@"+_cFiltro)
    _oMark:Refresh(.T.)

Endif	

Return _cFiltro

/*/{Protheus.doc} ValidCli
	Efetua a validação do código do cliente informado no parâmetro
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 27/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function ValidCli(_cCod, _cCnpj)

Local _lRet 	:= .T.
Local _cChave	:= ""

If ValType(_cCod) == "C" .And. !Empty(_cCod)

	SA1->(DbSetOrder(1))
	_cChave := XFilial("SA1")+_cCod //+_cLoja		

ElseIf ValType(_cCnpj) == "C"  .And. !Empty(_cCnpj)

	SA1->(DbSetOrder(3))
	_cChave := XFilial("SA1")+_cCnpj		

Endif

If !Empty(_cChave)

	_lRet := SA1->(DbSeek(_cChave))

	If !_lRet

		MsgInfo("Cliente Não localizado !", "Atenção")

	Endif 

Endif	

Return _lRet 

/*/{Protheus.doc} EnviaArquivos
	Envia para o Floor Plan os arquivos selecionados (chama da função ZFATF035())
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 27/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function EnviaArquivos( _oSay) 

Local _cMarca   := _oMark:Mark()
Local _cPasta   := ""
Local _cAlias 	:= GetNextAlias()
Local _lRet 	:= .F.
Local _cType 	:= OemToAnsi("Todos") + "(*.*) |*.*|"
Local _nSelLimite 	:= SuperGetMV('CMV_ZFI9RS',,30)  //Controle de registros selecionados permite seleção até a quantidade informada neste parâmetro
Local _nPos
Local _nRegSelect

Begin Sequence

	//verificar se foram selecionados os registros para envio
	/*If !_lCheckPDF .And. !_lCheckXML 

		MSGInfo("Informar se envia DANFE e XML  !","ATENCAO")
		Break

	Endif*/
 
    //Define o nome do alias temporário
	BeginSql Alias _cAlias  
        %NoParser%
       	SELECT SF2.R_E_C_N_O_    AS  NREGSF2
		FROM %Table:SF2% SF2
		WHERE SF2.%notDel%
			AND SF2.F2_FILIAL 	= %xFilial:SF2%
            AND SF2.F2_OK 		= %Exp:_cMarca%
		GROUP BY(SF2.R_E_C_N_O_)	
    EndSQL

    If  (_cAlias)->(Eof()) .Or. (_cAlias)->NREGSF2 == 0

		Break

    Endif

	(_cAlias)->(DbGotop())
	Count To _nRegSelect	
	(_cAlias)->(DbGotop())

	//Não permitir selecionar muitos registros
	If _nRegSelect > _nSelLimite  

		MSGInfo("Limite "+AllTrim(Str(_nSelLimite))+" de Seleção Registros atingido conforme parâmetro, não será gerado processo de envio  !","ATENCAO")
		Break

	Endif

	//Selecionar pasta para geração
	_cPasta := cGetFile(_cType, OemToAnsi("Selecione a Pasta "), 0,, .T.,GETF_LOCALFLOPPY + GETF_LOCALHARD + GETF_NETWORKDRIVE + GETF_RETDIRECTORY,)
	//³ Parametro: GETF_LOCALFLOPPY - Inclui o floppy drive local.   ³
	//³            GETF_LOCALHARD - Inclui o Harddisk local.         ³

	If Empty(_cPasta)

		MSGInfo("Necessário informar uma pasta para a geração do arquivo  !","ATENCAO")
		Break

	Endif

	_lRet := .T.
	_aMsgPrcEmail := {}  //Serão gravados todas as atividades e erros nesta matriz

    While (_cAlias)->(!Eof())

		SF2->(DbGoto((_cAlias)->NREGSF2))

        If SF2->F2_OK == _cMarca

			_oSay:SetText("Processando nota fisca: "+SF2->F2_DOC)
			ProcessMessage()
            //MProcDanfe(_cPasta, @_cArquivo)
            _lRet := SF2->(MProcDanfe(_cPasta, @_oSay))
			RecLock( "SF2", .F. )
			SF2->F2_OK := '  ' 
			SF2->(MsUnLock())

        Endif 

		(_cAlias)->(DbSkip()) 

    EndDo

	If Len(_aMsgPrcEmail) > 0

		_cMens 	:= "Inconsistências no envio dos e-mails"+ CRLF

		For _nPos := 1 To Len(_aMsgPrcEmail)

			_cMens += _aMsgPrcEmail[_nPos]

		Next

		_lRet 	:= .F.
		MsgInfo(_cMens, "Atenção")    

	Endif

	If _lRet 

		MsgInfo("Gerado arquivos conforme pasta "+_cPasta+" informada", "Atenção") 

	Endif 	

    _oMark:Refresh(.T.)
	_cArqCSV := Space(_nTamArqCSV)  //retirar informações do arquivo CSV caso existam 

End Sequence 

If Select(_cAlias) <> 0

	(_cAlias)->(DbCloseArea())
	Ferase(_cAlias+GetDBExtension())

Endif  

Return _lRet
