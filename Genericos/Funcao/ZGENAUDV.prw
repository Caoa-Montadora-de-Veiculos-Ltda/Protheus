#include "protheus.ch"
#Include "TOTVS.CH"
//#Include "fw-tlpp-object.th"
#include "topconn.ch"
#include "fwbrowse.ch"
#include 'fwmvcdef.ch'

/*/{Protheus.doc} ZGENAUDV
mOSTRAR TODAS AS TABELAS QUE POSSUEM aUDIT
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 13/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function ZGENAUDV()
Local _cTitulo 		:= "Visualização do Audit Trail"					As Character
Local _cTable		:= ""												As Character
Local _cAliasPesq	:= ""												As Character

Local _aArea		:= GetArea()										As Array	
Local _aSeek		:= {}												As Array
Local _aFilter		:= {}												As Array	
Local _aFields		:= {}												As Array

Local _lRet																As Logical

Local _oBrW																As Object
Local _oSay																As Object
Local _oTable															As Object

Begin Sequence 
	_lRet := U_ZGENUSER( RetCodUsr() ,"ZGENAUDV" ,.T.)	
	If !_lRet
		Break
	EndIf

	//Montagem arquivo temporario
	FwMsgRun(,{ |_oSay| _lRet := ZGENAUDV01( @_cAliasPesq, _cTitulo, @_aFields, @_aSeek, @_aFilter, @_cTable, @_oTable, @_oSay)   }, "Aguarde Selecionando Registros ", "Aguarde...")  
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

	_oBrW:lHeaderClick := .T.
	_oBrW:AddButton("Fechar"	, { || MsAguarde({|| CloseBrowse() },'Encerrando...')  },,2,,.F.)
	_oBrW:AddButton("Cadastro"	, { || MsAguarde({|| ZGENAUDV02(_cAliasPesq, _oBrW) },'Abrindo...')  },,2,,.F.)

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
RestArea(_aArea)
Return Nil

/*/{Protheus.doc} ZGENAUDV01
Abrir browse genérico para auditoria@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 13/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/
Static Function ZGENAUDV01( _cAliasPesq, _cTitulo, _aFields, _aSeek, _aFilter, _cTable, _oTable, _oSay)
Local _aStru		:= {}								As Array
Local _aCampos		 									As Array

Local _cQuery											As Character

Local _nPos												As Numeric
Local _nStatus											As Numeric

Local _lRet		:= .F.									As Logical

Begin Sequence
	_oSay:SetText("Verificando tabela de Auditoria ")

	_oSay:SetText("Preparando base temporaria")
	ProcessMessage()
	_cAliasPesq 	:= GetNextAlias()	
	_aCampos	:= {}
 	_aFields	:= {}								
 	_aFilter	:= {}								
	_aSeek		:= {}

	aAdd( _aCampos, {"TMP"	, "TABELA" 		, "C","Tabela"				, Len(SX2->X2_CHAVE)	, 000, "@!"	,.T.})
	aAdd( _aCampos, {"TMP"	, "NOME" 		, "C","Nome"				, Len(SX2->X2_NOME)		, 000, "@!"	,.T.})
	aAdd( _aCampos, {"TMP"	, "ARQUIVO" 	, "C","Arquivo"				, Len(SX2->X2_ARQUIVO)	, 000, "@!"	,.T.})
	aAdd( _aCampos, {"TMP"	, "NREGSX2" 	, "N","Número de Registros"	, 008					, 000, "@!"	,.F.})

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
		If _aCampos[_nPos,2] $ "TABELA_NOME"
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
    _oTable:AddIndex("INDEX1", {"TABELA"} )
    _oTable:AddIndex("INDEX2", {"NOME"} )
    _oTable:Create()
    //_cAliasPesq := _oTable:GetAlias()
    _cTable 	:= _oTable:GetRealName()

 	_oSay:SetText("Selecionando Registros ...")
	ProcessMessage()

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
    _cQuery += " SELECT SX2.X2_CHAVE 		AS TABELA		"+ CRLF
	_cQuery += "		,SX2.X2_NOME 		AS NOME			"+ CRLF
	_cQuery += "		,SX2.X2_ARQUIVO 	AS ARQUIVO		"+ CRLF
    _cQuery += "        ,SX2.R_E_C_N_O_     AS  NREGSX2 	"+ CRLF
    _cQuery += "        ,' '                AS  D_E_L_E_T_ 	"+ CRLF
    _cQuery += "        ,ROW_NUMBER() OVER (ORDER BY SX2.X2_ARQUIVO)  AS  R_E_C_N_O_ "+ CRLF    
	_cQuery += " FROM "+RetSqlName("SX2")+" SX2 			"+ CRLF
	_cQuery += " WHERE 	SX2.D_E_L_E_T_   = ' ' 				"+ CRLF 
	_cQuery += " 	AND EXISTS ( 	SELECT TABLE_NAME		"+ CRLF
	_cQuery += " 					FROM 	ALL_TABLES		"+ CRLF
	_cQuery += " 					WHERE 	LTRIM(RTRIM(TABLE_NAME)) = LTRIM(RTRIM(SX2.X2_ARQUIVO))||'_TTAT_LOG' "	+ CRLF   
	//_cQuery += " 				WHERE 	LTRIM(RTRIM(TABLE_NAME)) = LTRIM(RTRIM(SX2.X2_ARQUIVO))||'_TTAT_LOG'   
	_cQuery += " 			 ) " 		
	_nStatus := TCSqlExec(_cQuery)
    If (_nStatus < 0)
		FWAlertWarning("TCSQLError() " + TCSQLError(),"ATENÇÃO")
        Break    
    Endif

	//DbSelectArea(_cAliasPesq)
    (_cAliasPesq)->(DbGoTop())
	If (_cAliasPesq)->(Eof())
		FWAlertWarning( "Não existe dados para auditoria ", "ATENÇÃO" )
		Break
	Endif
	//Atualizae retorno
	_lRet := .T.	
 	
End Sequence

Return _lRet 



/*/{Protheus.doc} ZGENAUDV02
Abrir Browse com dados da tabela 
@type  		Static Function
@author 	DAC-Denilso   
@since 		01/04/2026
@version 	
@param 		
@return 	Logico
@example
(examples)
@see (links_or_references)
/*/
Static Function ZGENAUDV02(_cAliasPesq, _oBrW) 
Local _oBrWTab													As Object
Local _ctabela 													As Character
Local _lDeleted := .f.												As Logical

 	//If FWIsAdmin() .And. ! IsBlind()
 	If  ! IsBlind()
        //Mostra a pergunta, se ele quer trazer registros deletados
        If FWAlertYesNo("Deseja exibir registros apagados", "Confirma?")
            SET DELETED OFF
			_lDeleted := .t.
		Else
			SET DELETED ON
        EndIf
    EndIf
	_ctabela := (_cAliasPesq)->TABELA
	//Cria um Browse Simples instanciando o FWMBrowse
	_oBrWTab := FWMBrowse():New()
	//Define um alias para o Browse
	_oBrWTab:SetAlias(_ctabela)
	//Adiciona uma descrição para o Browse
	_oBrWTab:SetDescription('Dados da tabela ' + _ctabela)


    _oBrWTab:SetWalkThru(.F.)
    _oBrWTab:DisableConfig() 				// Desabilita a utilização do Browse
	_oBrWTab:DisableDetails()
    //_oBrW:DisableReport(.F.)
    _oBrWTab:SetAmbiente(.F.) 				//Habilita a utilização da funcionalidade Ambiente no Browse
    _oBrWTab:SetFixedBrowse(.T.)
	_oBrWTab:SetCanSaveArea(.T.)			//abertura de mais de uma  browse
	_oBrWTab:SetMenuDef("")				//Definimos a rotina que irá alimentar as opções do menu do Browse
	_oBrWTab:lHeaderClick := .T.
	_oBrWTab:AddButton("Fechar"		, { || MsAguarde({|| CloseBrowse() },'Encerrando...')  },,2,,.F.)
	_oBrWTab:AddButton("Audit Trail", { || MsAguarde({|| U_ZGENAUDIT(_ctabela, (_ctabela)->(Recno()) ) },'Abrindo...')  },,2,,.F.)

	_oBrWTab:AddLegend("!Deleted() "  	,"GREEN" 	   	,"ATIVO")
	_oBrWTab:AddLegend("Deleted()  "   	,"RED"   		,"APAGADO")

    _oBrWTab:Refresh(.T.)
	_oBrWTab:Activate()

	If !_lDeleted
		SET DELETED ON
	Endif

Return Nil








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


