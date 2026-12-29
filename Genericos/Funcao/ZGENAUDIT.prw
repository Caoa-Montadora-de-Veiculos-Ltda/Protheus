#Include "TOTVS.CH"
#include "topconn.ch"
#include "fwbrowse.ch"
#include 'fwmvcdef.ch'

/*/{Protheus.doc} ZGENAUDIT
Tela visualização Audit Trail
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 13/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/
User Function ZGENAUDIT(_cTabela, _nRecno)
Local _cTitulo 		:= "Visualização do Audit Trail"					As Character
Local _cTable		:= ""												As Character
Local _cBkpFunName	:= ""												As Character

Local _aArea		:= GetArea()										As Array	
Local _aSeek		:= {}												As Array
Local _aFilter		:= {}												As Array	
Local _aRotAntT 	:= {}												As Array
Local _aFields		:= {}												As Array

Local _lRet																As Logical

Local _oBrW																As Object
Local _oSay																As Object
Local _oTable															As Object
//Local  _oDlg															As Object

Default _cTabela := "" 		//Parametro para identificar a tabela que se deseja consultar a auditoria, ex: SX, SC, SD, etc... (3 primeiros caracteres do nome da tabela)
Default _nRecno  := 0    	//Parametro para identificar o recno do registro que se deseja consultar a auditoria

Private _cAliasPesq 	:= GetNextAlias()								As Character
Private aRotina   		:= {}											As Array

Begin Sequence 
	//Valido o Recno
	_nRecno := ZGENAUDTabela( _cTabela, _nRecno )
	If Empty(_cTabela) .Or. _nRecno == 0
		FWAlertWarning("Parâmetros inválidos para consulta de auditoria, tabela : "+_cTabela+" registro "+AllTrim(Str(_nRecno)), "ATENÇÃO")
		Break
	Endif 

	_cTitulo += " tabela : "+_cTabela
	_cTitulo += " Registro : "+AllTrim(Str(_nRecno))
	//Carrego aRotina para ser utilizada no menu do browse, verificando se a função foi chamada por uma rotina de inclusão, alteração ou exclusão, para exibir as opções de menu de acordo com a rotina.
	_aRotAntT 		:= If(type("aRotina")=="A",aRotina,{}) //Armazena aRotina para ser utilizada no browse
	//aRotina 		:= MenuDef()							//Define aRotina para ser utilizada no browse
	_cBkpFunName 	:= FunName()
	SetFunName('ZGENAUDIT')

	//Montagem arquivo temporario
	FwMsgRun(,{ |_oSay| _lRet := ZGENAUD01(_cTabela, _nRecno, _cTitulo, @_aFields, @_aSeek, @_aFilter, @_cTable, @_oTable, @_oSay)   }, "Aguarde Selecionando Registros ", "Aguarde...")  
	If !_lRet
		Break	
	Endif

	DbSelectArea(_cAliasPesq)
	(_cAliasPesq)->(DbGoTop())

	//DEFINE MSDIALOG _oDlg TITLE _cTitulo FROM 0,0 TO 500,500 PIXEL
	_oBrW := FWMBrowse():New()
	_oBrW:SetCanSaveArea(.T.)			//abertura de mais de uma  browse
	_oBrW:SetTemporary(.T.)
    _oBrW:SetAlias(_cAliasPesq)	
	_oBrW:SetMenuDef("")				//Definimos a rotina que irá alimentar as opções do menu do Browse
	_oBrW:SetFields(_aFields)
	//_oBrW:SetMainProc('ZGENAUDIT') //Removido: define apenas o processo da janela, nao o menu de acoes
	_oBrW:SetDescription(_cTitulo)		//Definimos o título que será exibido como método SetDescription
    _oBrW:SetWalkThru(.F.)
    _oBrW:DisableConfig() 				// Desabilita a utilização do Browse
	_oBrW:DisableDetails()
    //_oBrW:DisableReport(.F.)
    _oBrW:SetAmbiente(.F.) 				//Habilita a utilização da funcionalidade Ambiente no Browse
    _oBrW:SetFixedBrowse(.T.)
    _oBrW:SetSeek(.T.,_aSeek) 			//Habilita a utilização da pesquisa de registros no Browse
    _oBrW:SetUseFilter(.T.)
	_oBrW:SetDBFFilter(.T.)
	_oBrW:SetFilterDefault( "" ) 		//Exemplo de como inserir um filtro padrão >>> "TR_ST == 'A'"
	_oBrW:SetFieldFilter(_aFilter)
	_oBrW:SetCanSaveArea(.T.)			//abertura de mais de uma  browse

	//Chamado 000753 - Não trazer legenda quando for tabelas de contrato. - Dantas TOTVS - 18/06/2026 
	If !(_cTabela) $ ('CN9|CNC|CNA|CNB|CNZ')
		_oBrW:AddLegend("UPPER(ALLTRIM(OPER)) = 'I' "  	,"BLUE" 	   	,"INCLUSAO")
		_oBrW:AddLegend("UPPER(ALLTRIM(OPER)) = 'X'"   	,"RED"   		,"EXCLUSAO")
		_oBrW:AddLegend("UPPER(ALLTRIM(OPER)) = 'R'"   	,"YELLOW"   	,"RECUPERACAO")
		_oBrW:AddLegend("UPPER(ALLTRIM(OPER)) = 'U'"   	,"GREEN"     	,"ALTERACAO")
		_oBrW:AddLegend("UPPER(ALLTRIM(OPER)) = 'D' "  	,"BLACK" 		,"DEL FISICO")
		_oBrW:AddLegend("UPPER(ALLTRIM(OPER)) = '' " 	,"WHITE" 	   	,"NAO DEFINIDO")
	EndIf
	_oBrW:lHeaderClick := .T.
	_oBrW:AddButton("Fechar"		, { || MsAguarde({|| CloseBrowse() },'Encerrando...')  },,2,,.F.)
	_oBrW:AddButton("Visualizar"	, { || ZGENAUD04(_cAliasPesq) },,2,,.F.)

   //Ativamos a classe
    _oBrW:Refresh(.T.)
	_oBrW:Activate()
	//ACTIVATE MSDIALOG _oDlg CENTERED
End Sequence
If !Empty(_cAliasPesq) .And. Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	//Ferase(_cTable+GetDBExtension())
    _oTable:Delete()
Endif      

If Len(_aRotAntT) > 0
	_aRotina := _aRotAntT
Endif
 SetFunName(_cBkpFunName)

RestArea(_aArea)
Return Nil


/*/{Protheus.doc} ZGENAUD01
Abrir browse genérico para auditoria
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 13/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/
Static Function ZGENAUD01(_cTabela, _nRecno, _cTitulo, _aFields, _aSeek, _aFilter, _cTable, _oTable, _oSay)
//Local _aCampos	:= {} 								As Array
Local _aStru		:= {}								As Array
Local _aCampos		:= {} 								As Array

Local _cAliasTab 	:= GetNextAlias()					As Character
Local _cQuery											As Character
Local _cQryTmp											As Character
Local _cExtTable										As Character


Local _nPos												As Numeric
Local _nStatus											As Numeric

Local _lRet		:= .F.									As Logical

Begin Sequence
	_oSay:SetText("Verificando tabela de Auditoria "+_cTabela)
	_cExtTable := RetSqlName(_cTabela)+"_TTAT_LOG"
	BeginSql Alias _cAliasTab 
		SELECT COUNT(*) As NTOTABS
		FROM 	ALL_TABLES
		WHERE 	TABLE_NAME = %Exp:_cExtTable%   //'CT1010_TTAT_LOG'
 	EndSql
	If (_cAliasTab)->(Eof()) .Or. (_cAliasTab)->NTOTABS == 0 
		FWAlertWarning( "Não existe tabela "+_cTabela+" de auditoria", "ATENÇÃO" )
		Break
	Endif

	_oSay:SetText("Preparando base temporaria")
	ProcessMessage()
 	_aFields	:= {}								
 	_aFilter	:= {}								
	_aSeek		:= {}

	_aCampos 	:= ZGENAUD03()
	//montagem da estrutura e campos para o browse e tabela temporaria
	For _nPos := 1 To Len(_aCampos)
        If _aCampos[_nPos,Len(_aCampos[_nPos])]  //Valida se a coluna irá para o Browse
			//Cabeçalho do browse
            Aadd(_aFields,{ _aCampos[_nPos,4],;             //titulo
                            _aCampos[_nPos,2],;             //campo
                            _aCampos[_nPos,3],;             //tipo
                            _aCampos[_nPos,5],;             //tamanho    
                            _aCampos[_nPos,6],;             //decimal
                            _aCampos[_nPos,7];              //pict
                            })
			//filtro do browse
        	Aadd(_aFilter,{ _aCampos[_nPos,2],;             //campo
							_aCampos[_nPos,4],;             //titulo
        	                _aCampos[_nPos,3],;             //tipo
        	                _aCampos[_nPos,5],;             //tamanho    
        	                _aCampos[_nPos,6],;             //decimal
        	                _aCampos[_nPos,7];              //pict
        	                })
		Endif
		//Campos para a pesquisa podem ser campo que nõ aparecem no browse
		If _aCampos[_nPos,2] $ "DATAINC_ID_USUARIO_PROGRAMA_CAMPO"
    		aAdd(_aSeek,{_aCampos[_nPos,4],;             //titulo	
						{{"",;
						_aCampos[_nPos,3],;             //tipo
						_aCampos[_nPos,5],;				//tamanho
						_aCampos[_nPos,6],;				//decimal	
						_aCampos[_nPos,4],;				//titulo 
						_aCampos[_nPos,7];              //pict
						}}})

        Endif
        Aadd(_aStru, { _aCampos[_nPos,02], _aCampos[_nPos,03], _aCampos[_nPos,05], _aCampos[_nPos,06] })
	Next

	//prepara tabela temporaria
    _oTable := FWTemporaryTable():New(_cAliasPesq)
    _oTable:SetFields(_aStru)
    _oTable:AddIndex("INDEX1", {"DATAINC","CAMPO"}, .F. )
    _oTable:AddIndex("INDEX2", {"ID"} )
    _oTable:AddIndex("INDEX3", {"USUARIO"} )
    _oTable:AddIndex("INDEX4", {"PROGRAMA"} )
    _oTable:AddIndex("INDEX5", {"CAMPO"} )

    _oTable:Create()
    //_cAliasPesq := _oTable:GetAlias()
    _cTable 	:= _oTable:GetRealName()

 	_oSay:SetText("Selecionando Registros ...")
	ProcessMessage()
	//Carrega a query de auditoria para popular a tabela temporária do browse genérico
	_cQryTmp 	:= ZGENAUD02(_cTabela, _nRecno, _cExtTable) //Gera a query de auditoria

    _cQuery 	:= " INSERT INTO "+_cTable+"                                                                                    "+(Chr(13)+Chr(10))
    _cQuery 	+= " ("
    For _nPos 	:= 01 To Len(_aStru)
        _cQuery += _aStru[_nPos,1]
		//If _nPos < Len(_aStru)
        _cQuery += ", "
		//Else 
		//	_cQuery += "  "		
		//Endif 	
    NEXT _nPos
    _cQuery 	+= " D_E_L_E_T_, R_E_C_N_O_ "  
    _cQuery 	+= " )"+ CRLF
	//ACRESCENTO QUERY DE AUDITORIA
	_cQuery 	+= _cQryTmp

	_nStatus := TCSqlExec(_cQuery)
    If (_nStatus < 0)
		FWAlertWarning("TCSQLError() " + TCSQLError(),"ATENÇÃO")
        Break    
    Endif

	//DbSelectArea(_cAliasPesq)
    (_cAliasPesq)->(DbGoTop())
	If (_cAliasPesq)->(Eof())
		FWAlertWarning( "Não existe dados para auditoria Tabela "+_cTabela, "ATENÇÃO" )
		Break
	Endif
	(_cAliasPesq)->(DbSetOrder(1))
	OrdDescend( , , .T.)
    (_cAliasPesq)->(DbGoTop())
	//Atualizae retorno
	_lRet := .T.	
 	
End Sequence
If !Empty(_cAliasTab) .And. Select((_cAliasTab)) <> 0
	(_cAliasTab)->(DbCloseArea())
	Ferase(_cAliasTab+GetDBExtension())
Endif      

Return _lRet 

/*/{Protheus.doc} ZGENAUD02
Montar query de auditoria para popular tabela temporária do browse genérico
@type  		Static Function
@author 	DAC-Denilso   - Ajuste query Evandro
@since 		24/02/2026
@version 	
@param 		
@return 	Logico
@example
(examples)
@see (links_or_references)
/*/
Static Function ZGENAUD02(cTabela, nRecno,_cExtTable)
Local _cQuery									As Character
//Local _cFilial := FwXFilial()					As Character
	_cQuery := "SELECT"
//	_cQuery += " 			'"+_cFilial+"' AS FILIAL " + CRLF
    _cQuery += "  			 SUBSTR(TO_CHAR(TTAT_DTIME, 'DD/MM/YYYY HH24:MI:SS'),01,10) AS DATAINC " 				+ CRLF
	_cQuery += " 	        ,SUBSTR(TO_CHAR(TTAT_DTIME, 'DD/MM/YYYY HH24:MI:SS'),12,05) AS HORA " 					+ CRLF
	_cQuery += " 	        ,TTAT_USERID				AS ID " 													+ CRLF
	_cQuery += " 	        ,TTAT_USER					AS USUARIO " 												+ CRLF
	_cQuery += " 	        ,SUBSTR(TTAT_PROGRAM,1,50)  AS PROGRAMA " 												+ CRLF
	_cQuery += " 	         ,CASE " 																				+ CRLF
 	_cQuery += " 	                    WHEN TTAT_OPERATI = 'I'								THEN 'INCLUSAO' " 		+ CRLF
 	_cQuery += " 	                    WHEN TTAT_OPERATI = 'X' AND TTAT_DELET = '*' 		THEN 'EXCLUSAO' " 		+ CRLF
   	_cQuery += " 	                    WHEN TTAT_OPERATI = 'X' AND TTAT_DELET = ' ' 		THEN 'RECUPERACAO'" 	+ CRLF
   	_cQuery += " 	                    WHEN TTAT_OPERATI = 'U'								THEN 'ALTERACAO'" 		+ CRLF
 	_cQuery += " 	                    WHEN TTAT_OPERATI = 'D'								THEN 'DEL FISICO' " 	+ CRLF
 	_cQuery += " 	        	        ELSE 'NAO ENCONTRADO' " 													+ CRLF
    _cQuery += " 	        END 						AS OPERACAO " 												+ CRLF

	_cQuery += " 	        ,TTAT_OPERATI				AS OPER " 													+ CRLF  //ACRESCENTADO PARA VALIDAR TIPO DE OPERACAO

	_cQuery += " 	        ,TTAT_FIELD					AS CAMPO " 													+ CRLF
	_cQuery += " 	        ,SX3.X3_TITULO 				AS TITULO " 												+ CRLF
	_cQuery += " 	        ,SUBSTR(TTAT_COLD,1,300)	AS C_ANTIGO " 												+ CRLF
	_cQuery += " 	        ,SUBSTR(TTAT_CNEW,1,300)  	AS C_NOVO " 												+ CRLF
	//_cQuery += " 	        ,TTAT_COLD					AS CONTEUDO_ANTIGO " + CRLF
	//_cQuery += " 	        ,TTAT_CNEW  				AS CONTEUDO_NOVO " + CRLF
    _cQuery += "        	,' '                		AS  D_E_L_E_T_ "											+ CRLF
    _cQuery += "        	,ROW_NUMBER() OVER (ORDER BY TTAT_DTIME, TTAT_USERID, TTAT_FIELD )     AS  R_E_C_N_O_ "	+ CRLF    

    _cQuery += " FROM "+ _cExtTable		//AllTrim(cTabela ) +"010_TTAT_LOG " 														+ CRLF
    _cQuery += " 	LEFT JOIN SX3010 SX3 " 																			+ CRLF
    _cQuery += " 	ON SX3.X3_ARQUIVO = '"  + AllTrim(cTabela ) + "' " 												+ CRLF
    _cQuery += " 	AND RTRIM(SX3.X3_CAMPO) = RTRIM(TTAT_FIELD) " 													+ CRLF
    _cQuery += " 	AND SX3.D_E_L_E_T_ = ' ' " 																		+ CRLF
    _cQuery += " WHERE TTAT_RECNO = '"  + AllTrim(Str(nRecno)) + "' " 												+ CRLF
    _cQuery += " AND RTRIM(TTAT_COLD) || RTRIM(TTAT_CNEW) <> ' ' " 													+ CRLF
	//_cQuery += " AND TTAT_OPERATI || TTAT_DELET  NOT IN ('X ') " + CRLF //REMOVE RECUPERADO
	//_cQuery += " AND TTAT_OPERATI || TTAT_DELET  NOT IN ('X*') " + CRLF //REMOVE EXCLUIDO
    _cQuery += " ORDER BY TTAT_DTIME DESC " 																		+ CRLF

Return _cQuery


/*/{Protheus.doc} ZGENAUD03
Montar Campos de auditoria para popular tabela temporária do browse genérico
@type  		Static Function
@author 	DAC-Denilso   - Ajuste query Evandro
@since 		24/02/2026
@version 	
@param 		
@return 	Logico
@example
(examples)
@see (links_or_references)
@history 	CHAMADO 000897 - Erro na visualização do Audit Trail - Odair 23/10/2026
@history 	16/12/2026; Joni; Merge com Produção: conteúdo limitado a 300 posições e ordem decrescente na consulta.
/*/
Static Function ZGENAUD03()
Local _aCampos	:= {} 								As Array
    //Campos que serao incluídos no browse mas criados na tabela
   	//aAdd( _aCampos, {"TTAT"	, "FILIAL" 			, "C","Filial"			, Len(Fwxfilial()), 000, 		,.F.})
   	aAdd( _aCampos, {"TTAT"	, "DATAINC" 		, "C","Data"			, 010, 000, "@D"	,.T.})
	aAdd( _aCampos, {"TTAT"	, "HORA" 			, "C","Hora"			, 005, 000, 		,.T.})
	aAdd( _aCampos, {"TTAT"	, "ID" 				, "C","ID"				, 010, 000, 		,.T.})
	aAdd( _aCampos, {"TTAT"	, "USUARIO" 		, "C","Usuario"			, 050, 000, 		,.T.})
	aAdd( _aCampos, {"TTAT"	, "PROGRAMA" 		, "C","Programa"		, 050, 000, 		,.T.})
	aAdd( _aCampos, {"TTAT"	, "OPERACAO"		, "C","Operacao"		, 020, 000, 		,.T.})
	aAdd( _aCampos, {"TTAT"	, "OPER"			, "C","Operacao"		, 001, 000, 		,.F.})
	aAdd( _aCampos, {"TTAT" , "CAMPO" 			, "C","Campo"			, 100, 000, 		,.T.})
	aAdd( _aCampos, {"SX3"	, "TITULO" 			, "C","Titulo"			, 050, 000, 		,.T.})
	aAdd( _aCampos, {"TTAT"	, "C_ANTIGO"		, "C","Conteudo Antigo"	, 300, 000, 		,.T.})
	aAdd( _aCampos, {"TTAT"	, "C_NOVO"			, "C","Conteudo Novo"	, 300, 000, 		,.T.})
Return _aCampos


/*/{Protheus.doc} MenuDef
Menu de opções do browse genérico de auditoria, onde são definidas as opções de menu que serão exibidas ao clicar com o mouse sobre um registro do browse, podendo ser parametrizado para exibir opções de acordo com a rotina que chamou a função de auditoria.
@type  		Static Function
@author 	DAC-Denilso   
@since 		24/02/2026
@version 	
@param 		
@return 	Logico
@example
(examples)
@see (links_or_references)
/*/
Static Function MenuDef()
	Local _aRot := {}
	//Adicionando opções
	//ADD OPTION _aRot TITLE 'Visualizar' ACTION 'VIEWDEF.ZGENAUDIT' OPERATION MODEL_OPERATION_VIEW   ACCESS 0 //OPERATION 1
Return _aRot


/*/{Protheus.doc} ModelDef
Modelo de dados utilizado para o browse genérico de auditoria, onde são definidos os campos que serão exibidos no browse, chaves primárias, descrição do modelo, entre outros parâmetros relacionados ao modelo de dados.
@type  		Static Function
@author 	DAC-Denilso   
@since 		24/02/2026
@version 	
@param 		
@return 	Logico
@example
(examples)
@see (links_or_references)
/*/
Static Function ModelDef()
//Criação do objeto do modelo de dados
Local _oModel 	 										As Object
Local _aCab 	:= {}									As Array
Local _aCampos 	:= ZGENAUD03()							As Array
Local _cTitulo 	:= "Visualização do Audit Trail"		As Character
Local _nPos												As Numeric

//Criação da estrutura de dados utilizada na interface
Local _oStTMP := FWFormModelStruct():New()		As Object
	//Caregando os campos para a estrutura do modelo, onde cada campo é composto por:
	//aAdd( _aCampos, {"TTAT"	, "DATAINC" 		, "C","Data"			, 010, 000, "@D"	,.T.})
	//[01]  C   Referencia
	//[02]  C   Campo da tabela
	//[03]  C   Tipo do campo
	//[04]  C   Titulo do campo
	//[05]  N   Tamanho do campo
	//[06]  N   Decimal do campo
	//[07]  C   Picture do campo
	//[08]  L   Indica se o campo é obrigatório ou não	

	For _nPos := 1 To Len(_aCampos)
		AAdd(_aCab, _aCampos[_nPos,2])	//campo
	Next	
	_oStTMP:AddTable(_cAliasPesq, _aCab, "Auditoria")

	For _nPos := 1 To Len(_aCampos)
		//Adiciona os campos da estrutura
		_oStTMP:AddField(;
						_aCampos[_nPos,4],;      		//titulo                                                                             // [01]  C   Titulo do campo
						_aCampos[_nPos,4],;       		//link                                                                             // [01]  C   Titulo do campo
						_aCampos[_nPos,2],;             //campo                                                                                // [03]  C   Id do Field
						_aCampos[_nPos,3],;             //tipo                                                                                     // [04]  C   Tipo do campo
						_aCampos[_nPos,5],;             //tamanho                                                                                         // [05]  N   Tamanho do campo
						_aCampos[_nPos,6],;             //decimal                                                                                         // [06]  N   Decimal do campo
						Nil,;                                                                                       // [07]  B   Code-block de validação do campo
						Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
						{},;                                                                                        // [09]  A   Lista de valores permitido do campo
						.T.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
						FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,("+_cAliasPesq+")->"+_aCampos[_nPos,2]+",'')" ),;                   // [11]  B   Code-block de inicializacao do campo
						.T.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
						.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
						.F.)                                                                                        // [14]  L   Indica se o campo é virtual
	Next
	_oModel := FWModelActive()
	//Instanciando o modelo, não é recomendado colocar nome da user function (por causa do u_), respeitando 10 caracteres
	_oModel := MPFormModel():New("ZGENAUDITM",/*bPre*/, /*bPos*/,/*bCommit*/,/*bCancel*/) 
	//Atribuindo formulários para o modelo
	_oModel:AddFields("FORMTMP",/*cOwner*/,_oStTMP)
	//Setando a chave primária da rotina
	_oModel:SetPrimaryKey({'R_E_C_N_O_'})
	//Adicionando descrição ao modelo
	_oModel:SetDescription(_cTitulo)
	//Setando a descrição do formulário
	_oModel:GetModel("FORMTMP"):SetDescription(_cTitulo)
Return _oModel


/*/{Protheus.doc} ViewDef
ViiewDef da rotina de auditoria, onde é definido a interface que será exibida para o usuário ao acessar a funcionalidade de auditoria, podendo ser parametrizado para exibir campos, títulos, entre outros parâmetros relacionados à interface do usuário.
@type  		Static Function
@author 	DAC-Denilso   
@since 		24/02/2026
@version 	
@param 		
@return 	Logico
@example
(examples)
@see (links_or_references)
/*/
Static Function ViewDef()
Local _oModel 	:= FWLoadModel("ZGENAUDIT")			As Object
Local _oStTMP 	:= FWFormViewStruct():New()				As Object
Local _oView 	:= Nil									As Object
Local _cTitulo 	:= "Visualização do Audit Trail"		As Character
Local _aCampos 	:= ZGENAUD03()							As Array
Local _nPos												As Numeric						

	//Adicionando campos da estrutura
	For _nPos := 1 To Len(_aCampos)
		_oStTMP:AddField(;
						_aCampos[_nPos,2],;      	// [01]  C   Nome do Campo
						StrZero(_nPos,2),;          // [02]  C   Ordem
						_aCampos[_nPos,4],;      	// [03]  C   Titulo do campo
						_aCampos[_nPos,4],;      	// [04]  C   Descricao do campo
						Nil,;                       // [05]  A   Array com Help
						_aCampos[_nPos,3],;     	// [06]  C   Tipo do campo
						_aCampos[_nPos,7],;      	// [07]  C   Picture
						Nil,;                       // [08]  B   Bloco de PictTre Var
						Nil,;                       // [09]  C   Consulta F3
						Iif(INCLUI, .T., .F.),;     // [10]  L   Indica se o campo é alteravel
						Nil,;                       // [11]  C   Pasta do campo
						Nil,;                       // [12]  C   Agrupamento do campo
						Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
						Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
						Nil,;                       // [15]  C   Inicializador de Browse
						Nil,;                       // [16]  L   Indica se o campo é virtual
						Nil,;                       // [17]  C   Picture Variavel
						Nil)                        // [18]  L   Indica pulo de linha após o campo
	Next

	//Criando a view que será o retorno da função e setando o modelo da rotina
	_oView := FWFormView():New()
	_oView:SetModel(_oModel)
	//Atribuindo formulários para interface
	_oView:AddField("VIEW_TMP", _oStTMP, "FORMTMP")
	//Criando um container com nome tela com 100%
	_oView:CreateHorizontalBox("TELA",100)
	//Colocando título do formulário
	_oView:EnableTitleView('VIEW_TMP', _cTitulo )  
	//Força o fechamento da janela na confirmação
	_oView:SetCloseOnOk({||.T.})
	//O formulário da interface será colocado dentro do container
	_oView:SetOwnerView("VIEW_TMP","TELA")
Return _oView




/*/{Protheus.doc} ZGENAUD04
Exibe o registro de auditoria posicionado no browse em tela cheia, no formato híbrido: grid (atributo x conteúdo) na parte superior e um campo de texto somente leitura na parte inferior, que mostra o conteúdo completo da linha selecionada (útil para os campos de conteúdo antigo/novo). A janela acompanha a área útil da tela do usuário.
@type  		Static Function
@author 	Saulo Colpa
@since 		16/06/2026
@version 	P11,P12
@param 		_cAliasFile, Character, Alias da tabela temporária do browse
@return 	Nil
/*/
Static Function ZGENAUD04(_cAliasFile)
Local _oDlg										As Object
Local _oLbx										As Object
Local _oMemo									As Object
Local _oFont									As Object
Local _aCampos	:= ZGENAUD03()						As Array
Local _aHeader	:= {"Atributo", "Conteúdo"}			As Array
Local _aDados	:= {}								As Array
Local _aSize	:= MsAdvSize()						As Array
Local _cSel		:= ""								As Character
Local _nPos										As Numeric

	//Valida se há registro posicionado no browse
	If Empty(_cAliasFile) .Or. Select(_cAliasFile) == 0 .Or. (_cAliasFile)->(Eof())
		FWAlertWarning("Nenhum registro posicionado para visualização.", "ATENÇÃO")
		Return Nil
	Endif

	//Monta as linhas da tabela (atributo x conteúdo) com os campos marcados para exibição
	For _nPos := 1 To Len(_aCampos)
		If !_aCampos[_nPos, Len(_aCampos[_nPos])]
			Loop
		Endif
		aAdd(_aDados, { AllTrim(_aCampos[_nPos, 4]), AllTrim(cValToChar((_cAliasFile)->&(_aCampos[_nPos, 2]))) })
	Next

	//Inicializa o conteúdo exibido no rodapé com a primeira linha
	If Len(_aDados) > 0
		_cSel := _aDados[1, 2]
	Endif

	DEFINE FONT _oFont NAME "Courier New" SIZE 0, -12

	//Janela em tela cheia conforme a área útil da tela do usuário
	DEFINE MSDIALOG _oDlg TITLE "Visualização do registro de auditoria" FROM _aSize[7], 0 TO _aSize[6], _aSize[5] PIXEL

	//Rodapé: campo de texto somente leitura com o conteúdo completo da linha selecionada
	_oMemo := TMultiGet():New(0, 0, {|_u| _cSel }, _oDlg, 100, 150, _oFont)
	_oMemo:Align		:= CONTROL_ALIGN_BOTTOM
	_oMemo:lReadOnly	:= .T.

	//Tabela (grid) somente leitura ocupando o restante da janela; colunas redimensionáveis
	_oLbx := TWBrowse():New(0, 0, 0, 0,, _aHeader, {120, 600}, _oDlg)
	_oLbx:SetArray(_aDados)
	_oLbx:bLine := {|| { _aDados[_oLbx:nAt, 1], _aDados[_oLbx:nAt, 2] } }
	_oLbx:bChange := {|| _cSel := _aDados[_oLbx:nAt, 2], _oMemo:Refresh() }
	_oLbx:Align := CONTROL_ALIGN_ALLCLIENT

	ACTIVATE MSDIALOG _oDlg CENTERED

Return Nil

/*/{Protheus.doc} nomeStaticFunction
@description Funcionalidade para verificar se existe auditoria em determinada tabela avaliando variaveis de memoria, pois as vezes não esta posicionando no registro )
@type  		Static Function
@author 	user
@since 		05/05/2026
@version 	
@param 		param_name, param_type, param_descr
@return 	return_var, return_type, return_description
@history 	GAP588 - Inclusão da chamada do Audit  DAC 13/03/2026
@example
@see (links_or_references)
/*/
Static Function ZGENAUDTabela( _cTabela, _nRecno )
Local _nReg											As Numeric
Local _nRegTab										As Numeric
Local _nPos 										As Numeric
Local _aArea		:= GetArea()					As Array	
Local _aCampos 		:= {}							As Array
Local _cCampos		:= ""							As Character
Local _cDelimitador	:= "+"							As Character

Default _cTabela := ""
Default _nRecno	 := 0

Begin Sequence
	_nReg := 0
	If Empty(_cTabela)
		Break
	Endif 
	DbSelectArea(_cTabela)
	_cCampos 	:= (_cTabela)->(INDEXKEY(1))
	If Valtype(_cCampos)  <> "C"
		Break
	Endif 
	_aCampos 	:= StrTokArr(_cCampos, _cDelimitador)
	_cChave		:= ""
	For _nPos := 1 To Len(_aCampos)
		_cCampos:= "M->"+_aCampos[_nPos]
		_cType 	:= Type(_cCampos) 
		If _cType == "U"
			Break
		ElseIf _cType == "C"
			_cChave += &(_cCampos) 
		ElseIf _cType == "N"
			_cChave += AllTrim(Str(&(_cCampos))) 
		ElseIf _cType == "D"
			_cChave += DtoS(&(_cCampos)) 
		Endif 
	Next
	If Empty(_cChave)
		Break 
	Endif 
	_cChave 	:= SubsTr(_cChave,1,Len(_cChave)-1)  //retirar "+"
	_nRegTab	:= (_cTabela)->(Recno()) 
	(_cTabela)->(DbSetOrder(1))  //GUH_FILIAL+GUH_CCUSTO 
	If (_cTabela)->(DbSeek(_cChave))
		_nReg := (_cTabela)->(Recno())
	Endif 
	(_cTabela)->(DbGoto(_nRegTab))	
	If _nReg > 0 
		_nRecno := _nReg
	Endif 
End Sequence 
RestArea(_aArea)
Return _nRecno
