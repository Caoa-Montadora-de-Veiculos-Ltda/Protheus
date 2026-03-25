#Include "Protheus.Ch"
#Include "Totvs.Ch"
#include 'parmtype.ch'
#include "TBICONN.CH"
#include 'TOPCONN.CH'
#Include 'FWMVCDEF.CH'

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

Local _cGrpMot	:= AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))	As Character	// GAP474 - ANAPOLIS
Local _oSay

Static cTitulo := "Monitor de Notas Fiscais - Floor Plan" 							// Titulo do monitor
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
 
	oBrowse:AddButton("Processar"  	, { || FwMsgRun(,{ | _oSay | SelNotas( @_oSay) } , "Processando Curva ABC", "Aguarde...")  },,,, .F., 2 )  
	//oBrowse:AddButton("Gerar Excel"  	, { || FwMsgRun(,{ | _oSay | ZPECF40PL_PlanilhaCurvaABC( @_oSay)  } , "Gerar Excel Curva ABC", "Aguarde...")  },,,, .F., 2 )   

	oBrowse:Refresh(.T.)
    oBrowse:Activate()

End Sequence

Return

/*/{Protheus.doc} SelNotas
	(long_description)
	@type  Static Function
	@author user
	@since 24/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function SelNotas(_oSay)

// Arrays
Local _aSays	    := {}
Local _aButtons	    := {}  
Local _aPar    	    := {}
Local _aRet    	    := {}

Local _nRet			:= 0
Local _cChave		:= ""
Local _lRet			:= .T.
Local _nPos

// Parametros
Local cCliente	:= Space(TamSx3("A1_COD")[1]) 
//Local cNotaFiscal	:= ""
Local dEmissaoDe	:= Date()
Local dEmissaoAte	:= Date()

Begin Sequence

	If !_lRet

		Break

	EndIf

	//Garantir que o processamento seja unico
	_cChave		:= AllTrim(FWCodEmp())+"ZFATF038"

	If !LockByName(_cChave,.T.,.T.)  

		//tentar locar por 10 segundos caso Nao consiga Nao prosseguir
		_lRet := .F.

		For _nPos := 1 To 10

			Sleep( 3000 ) // Para o processamento por 3 segundos

			If LockByName("_cChave",.T.,.T.)

				_lRet := .T.

			EndIf

		Next

		If !_lRet

			MSGINFO("Já existe um processamento em execução rotina ZFATF038, aguarde!", "[ZFATF038] - Atenção" )
			Break

		EndIf

	EndIf

	aAdd( _aPar , { 1 , OemToAnsi( "Cliente        : " ) , cCliente	   , "@!" , ".T." , "SA1CLI" , ".T." , 100 , .F. } ) 
	//aAdd( _aPar , { 1 , OemToAnsi( "Nota Fiscal    : " ) , cNotaFiscal , "@!" , ".T." , "SB1"	 , ".T." , 100 , .T. } ) // verificar se será necessário buscar por NF
	aAdd( _aPar , { 1 , OemToAnsi( "Emissão de     : " ) , dEmissaoDe	   , "@D" , ".T." , 	     , ".T." , 100 , .T. } ) 
	aAdd( _aPar , { 1 , OemToAnsi( "Emissão ate    : " ) , dEmissaoAte	   , "@D" , ".T." , 	     , ".T." , 100 , .T. } ) 

	// Monta Tela principal
	aAdd(_aSays,OemToAnsi("Este programa tem como objetivo a seleção das Notas Fiscais")) 
	aAdd(_aSays,OemToAnsi("a serem enviadas para o Banco SAFRA (Floor Plan).")) 

	aAdd(_aButtons, { 1,.T.,{|o| FechaBatch(),_nRet:=1											}})
	aAdd(_aButtons, { 2,.T.,{|o| FechaBatch()													}})
	aAdd(_aButtons, { 5,.T.,{|o| ParamBox(_aPar,cTitulo,@_aRet,,,.T.,,,,"ZFATF038",.T.,.T.) 	}})

	FormBatch( cTitulo, _aSays, _aButtons )

	If _nRet <> 1

		Break

	Endif

	If Len(_aRet) == 0

		Help( , ,OemToAnsi("Atenção"),,OemToAnsi("Necessário informar os parâmetros"),4,1)   
		Break 

	Endif

	cCliente	:= _aRet[1]
	dEmissaoDe		:= _aRet[2]
	dEmissaoAte	:= _aRet[3]

	FwMsgRun(,{ |_oSay| ZFATF038QY(_aRet, @_oSay ) }, "Buscando Notas Fiscais", "Aguarde...")  

	oBrowse:Refresh(.T.)

End Sequence

//Desbloquear processamento
If !Empty(_cChave)

	UnLockByName(_cChave,.T.,.T.)

Endif

Return

/*/{Protheus.doc} ZFATF038QY
	Busca NFs a serem selecionadas
	@type  Static Function
	@author user
	@since 24/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function ZFATF038QY()
 
    Local aArea         := GetArea()
    Local oTempTable := Nil
    Local cTempTable := ""   
    Local nIndice     := 0    
    Local aColumns := {}    
    Local oMarkBrowse
     
    //Constrói estrutura da temporária
    cTempTable := fBuildTmp(@oTempTable) 
     
    DbSelectArea(cTempTable)
    (cTempTable)->( DbSetOrder(1) )
    (cTempTable)->( DbGoTop() )
    lAcao := .T.
    //Alimenta a tabela temporária para teste.        
    For nIndice := 1 To 10                                
        If( RecLock(cTempTable, lAcao) )            
            (cTempTable)->ANO       := "2020"
            (cTempTable)->PRODUTO := "PRODUTO - "+cValToChar(nIndice)
            MsUnLock()
        EndIf
    Next
     
    //Constrói estrutura das colunas do FWMarkBrowse
    aColumns := fBuildColumns()
     
    //Criando o FWMarkBrowse
    oMarkBrowse := FWMarkBrowse():New()
    oMarkBrowse:SetAlias(cTempTable)                
    oMarkBrowse:SetDescription('Seleção Tabela Temporária')
    oMarkBrowse:DisableReport()
    oMarkBrowse:SetFieldMark( 'OK' )    //Campo que será marcado/descmarcado
    oMarkBrowse:SetTemporary(.T.)
    oMarkBrowse:SetColumns(aColumns)
         
    //Inicializa com todos registros marcados
    oMarkBrowse:AllMark() 
        
    //Ativando a janela
    oMarkBrowse:Activate()
         
    oTempTable:Delete()
    oMarkBrowse:DeActivate()
    FreeObj(oTempTable)
    FreeObj(oMarkBrowse)
    RestArea( aArea )
Return 
 
/*
    Descrição: Constrói tabela temporária.
    Data     : 26/05/2020
    Param    : Object, Endereço do content da temporária
    Return   : Character, nome da tabela criada.    
*/
Static Function fBuildTmp(oTempTable)
 
    Local cAliasTemp := "ZMARC_"+FWTimeStamp(1)
    Local aFields    := {}
         
    //Monta estrutura de campos da temporária
    aAdd(aFields, { "OK"       , "C", 2, 0 })
    aAdd(aFields, { "ANO"      , "C", 4, 0 })
    aAdd(aFields, { "PRODUTO"  , GetSx3Cache("B1_COD","X3_TIPO"), GetSx3Cache("B1_COD","X3_TAMANHO"), GetSx3Cache("B1_COD","X3_DECIMAL")  })
         
    oTempTable:= FWTemporaryTable():New(cAliasTemp)
    oTemptable:SetFields( aFields )
    oTempTable:AddIndex("01", {"PRODUTO"} )    
    oTempTable:Create()    
 
Return oTempTable:GetAlias()
 
/*
    Descrição: Constrói estrutura das colunas que serão apresentadas na tela.
    Data     : 26/05/2020
    Return   : Nil        
*/
Static Function fBuildColumns()
     
    Local nX       := 0 
    Local aColumns := {}
    Local aStruct  := {}
     
    AAdd(aStruct, {"OK"           , "C", 2 , 0})
    AAdd(aStruct, {"ANO"        , "C", 4 , 0})
    AAdd(aStruct, {"PRODUTO"   , "C",20 , 0})
             
    For nX := 2 To Len(aStruct)    
        AAdd(aColumns,FWBrwColumn():New())
        aColumns[Len(aColumns)]:SetData( &("{||"+aStruct[nX][1]+"}") )
        aColumns[Len(aColumns)]:SetTitle(aStruct[nX][1])
        aColumns[Len(aColumns)]:SetSize(aStruct[nX][3])
        aColumns[Len(aColumns)]:SetDecimal(aStruct[nX][4])              
    Next nX
Return aColumns




























/*/{Protheus.doc} ZFATF038QY
	Busca NFs a serem selecionadas
	@type  Static Function
	@author user
	@since 24/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
/*
Static Function ZFATF038QY(_aRet, _oSay)

Local _cTable 		:= RetSqlName("SZO")
Local cCliente		:= _aRet[1]
Local dEmissaoDe	:= _aRet[2]
Local dEmissaoAte	:= _aRet[3]
Local cMarca 		:= GetMark()
Local cTmpAlias   	:= ""
Local _aStruct 		:= {}	//SZO->(DbStruct())
Local cQuery 		:= ""
Local _nPos
Local nCnt 			:= 0
Local _oTable		:= FWTemporaryTable():New()
Local oMB 			:= FWMarkBrowse():New()

Begin Sequence

	_oSay:SetText("Aguarde preparando informacoes - Hora: "+Time())
	ProcessMessage()

	//Campos constantes na Query
	Aadd(_aStruct, "F2_DOC" 	) 
	Aadd(_aStruct, "F2_SERIE"   )
	Aadd(_aStruct, "F2_CLIENTE"	)
	Aadd(_aStruct, "F2_LOJA"  	)  
	Aadd(_aStruct, "F2_EMISSAO"	) 

	_aStru := {}

    For _nPos := 1 To Len(_aStruct)

        _aTamSx3 := TamSX3(_aStruct[_nPos])
        Aadd(_aStru, {_aStruct[_nPos], _aTamSx3[03], _aTamSx3[01], _aTamSx3[02] })

    Next

    //_cTable := GetNextAlias()
    _oTable:SetFields(_aStru)
    _oTable:AddIndex("INDEX1", {"F2_DOC"} )
    _oTable:Create()
    cTmpAlias := _oTable:GetAlias()

    _cTable := _oTable:GetRealName()
	
	cQuery := " INSERT INTO " + _cTable + CRLF
    cQuery += " ( "
    For _nPos := 01 To Len(_aStruct)
        cQuery += _aStruct[_nPos]
   	    cQuery += ", "
    Next _nPos
    
	cQuery += " D_E_L_E_T_, R_E_C_N_O_ "   //campos que Nao aparecem no browse e devem ser preenchidos
    cQuery += " ) "																				+ CRLF

    cQuery += "SELECT "																				+ CRLF
    cQuery += "    SF2.F2_DOC "																		+ CRLF
    cQuery += "    ,SF2.F2_SERIE "																	+ CRLF
    cQuery += "    ,SF2.F2_CLIENTE "																+ CRLF
    cQuery += "    ,SF2.F2_LOJA "																	+ CRLF
    cQuery += "    ,SF2.F2_EMISSAO "																+ CRLF
	cQuery += "	   ,SF2.D_E_L_E_T_ "																+ CRLF
	cQuery += "	   ,SF2.R_E_C_N_O_ "																+ CRLF
    cQuery += "FROM "+RetSqlName("SF2")+" SF2 "														+ CRLF
    cQuery += "WHERE  SF2.F2_FILIAL = '" + FwXFilial("SF2") + "' "									+ CRLF
    If !Empty(cCliente)
		cQuery += "AND SF2.F2_CLIENTE = '" + cCliente + "' "										+ CRLF
    EndIf
	cQuery += "AND SF2.F2_EMISSAO BETWEEN " + DtoS(dEmissaoDe) + " AND " + DtoS(dEmissaoAte) + " "	+ CRLF
    cQuery += "AND SF2.F2_FIMP = 'S' "																+ CRLF
    cQuery += "AND SF2.D_E_L_E_T_ = ' ' " 															+ CRLF

	If TCSqlExec( cQuery ) < 0
		MsgStop( "Erro ao montar lista de notas: " + TCSQLError(), "zSelNotas" )
		_oTable:Delete()
		Return
	EndIf

	If Select( cTmpAlias ) > 0
		DbSelectArea( cTmpAlias )
		( cTmpAlias )->( DbGoTop() )
		While !( cTmpAlias )->( Eof() )
			nCnt++
			( cTmpAlias )->( DbSkip() )
		EndDo
	EndIf

	If nCnt == 0
		MsgInfo( "Nenhuma nota carregada na lista temporária (0 registros)." , "zSelNotas" )
		_oTable:Delete()
		Return
	EndIf
	/*
	// Define colunas exibidas no MarkBrowse
	aCols := { {'OK',"",'OK'}, {'F2_DOC',"",'Documento'}, {'F2_SERIE',"",'Série'}, {'F2_CLIENTE',"",'Cliente'}, {'F2_LOJA',"",'Loja'}, {'F2_EMISSAO',"",'Emissao'} }

	oMB:SetDescription("Selecionar Notas - ZB1")
	oMB:SetAlias( _oTable:GetAlias() )
	oMB:SetFieldMark( "OK" )
	oMB:SetMark( cMarca, _oTable:GetAlias(), "OK" )
	oMB:DisableReport()
	// Exibir somente os campos que interessam no MarkBrowse
	oMB:SetOnlyFields(aCols)

	// Garante que a área da tabela temporária esteja selecionada antes de ativar o MarkBrowse
	DbSelectArea( _oTable:GetAlias() )
	oMB:AddButton("Enviar Selecionadas", { || SendMarkedToProcess( _oTable:GetAlias(), _oTable ) },,,, .F., 1 )
	oMB:AddButton("Sair", { || Self:End() },,,, .F., 2 )
	oMB:Activate()
	
End Sequence

return
*/
