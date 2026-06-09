#INCLUDE "TOTVS.CH"
#Include "FWMVCDEF.CH"
#INCLUDE "RESTFUL.CH"

/*/{Protheus.doc} ZREST023
    Recebe o arquivo Json
@type       User Function
@author     Victor Gisoldi Matos
@since      04/01/2025
@version    1.0
@param      param_name, param_type, param_descr
@return     return_var, return_type, return_description
@example    (examples)
@see        (links_or_references) 
/*/
User Function ZREST023(_oJson, _cEmpFil, _cResp, _oJsonRet)

Local _aMsg	:=	{}	As Array

Private _aRetMsg	As Array
Private _aMsgRet	As Array

Default _cEmpFil	:= ""
Default _cResp		:= ""

Begin Sequence

	Conout( "INICIADO FUNCIONALIDADE ZREST023 em " + DtoC(Date()) + " as " + Time() )
	_aRetMsg := ZREST023Msg()   //Carregar tabela com erros
	_aMsgRet := {}				//carregar msg de erro

	// Processa o arquivo Json 
	If ZREST023PR( @_oJson , _cEmpFil , _cResp )

		//Realiza a consulta com as informacoes do Json
		If 	ZREST023CO( _oJson , @_oJsonRet )

			U_ZRETMsgJson( "ok" ,"" , _oJsonRet)

		Else

			_aMsg := U_ZSetMsgJson()

		Endif 

	EndIf

End Sequence

IF Len( _aMsg ) == 0	//Prevensão forçar o envia da mensagem para o REST

	_aMsg := U_ZSetMsgJson()

EndIf

Conout( "FINALIZADO FUNCIONALIDADE ZREST023 em " + DtoC( Date() ) + " as " + Time() )

Return _aMsg

/*/{Protheus.doc} ZREST023PR
	Valida as informacoes do arquivo Json 
@author 	Victor Gisoldi Matos
@since 		04/01/2025
@version 	1.0
@param 		oJson
@type 		function
@ Obs		Os paremetros de token, empresa e filial serão enviados no cabeçalho reader Json
/*/
Static Function ZREST023PR( _oJson , _cEmpFil , _cResp )

Local _cEmpresa	As Character
Local _cFilAtu	As Character
Local _lRet		As Logical
Local _nPos		As numeric

Begin Sequence

	_cEmpresa	:= ""
	_cFilAtu	:= ""
	_lRet		:= .F.
	_nPos 		:= At( "," , _cEmpFil )

	If _nPos <= 0 

		U_ZRETMsgJson( "empresa" , "nao informada tag empresa" )
        Break

    EndIf
	
	_cEmpresa := SubsTr( _cEmpFil , 1 , _nPos - 1 )
	_cFilAtu  := SubsTr( _cEmpFil , _nPos + 1 )

	If Empty( _cEmpresa )

		U_ZRETMsgJson( "empresa" , "nao informada tag empresa" )
        Break

	Endif
	
	If Empty( _cFilAtu )

		U_ZRETMsgJson( "filial" , "nao informada a filial na tag empresa" )
        Break

	Endif
	
	//Verifica a existencia empresa, para não ficar retornando erro 5, valida se a tabela esta abertar
	If Select("SM0") > 0

		SM0->(DbSetOrder(1))  // M0_CODIGO + M0_CODFIL

		If !SM0->(DbSeek(_cEmpresa+_cFilAtu))

			U_ZRETMsgJson( "empresa" , "Dados da empresa inconsistentes" )
        	Break

		Endif

	Endif
    
	//Tratar abertura da empresa conforme enviado no parametro
	If cEmpAnt <> _cEmpresa .or. cFilAnt <> _cFilAtu

    	RpcClearEnv() 
    	RPCSetType(3) 

    	If !RpcSetEnv( _cEmpresa , _cFilAtu , , , , GetEnvServer() , { } )

			U_ZRETMsgJson( "ambiente" , "Nao foi possivel acessar ambiente" )
        	Break

		Endif

	EndIf
	
	//Verificar se existe cadastro fornecedor , o Genérico não sendo 
	SA2->(DbSetOrder(3))  //FILIAL + CGC
	
	If !SA2->(DbSeek(FWxFilial("SA2")+_cResp))  //.And. _cResp <> STRZero(0,8)  //Deixar passar com tudo zero para validaçoes

		U_ZRETMsgJson( "responsavel" , "Nao Autorizado, Falta Cadastro" )
        Break

	Endif 	
	
	_lRet := ValidOJson( @_oJson , ) // Valida se os itens obrigatórios do Json estão preenchidos

End Sequence

Return _lRet

/*/{Protheus.doc} ZREST023CO
	Realiza a consulta, conforme informacoes recebidas
@author     Victor Gisoldi Matos
@since      04/01/2025
@version    1.0
@param 
@type       function
/*/

Static Function ZREST023CO( _oJson , _oJsonRet )

Local _cAliasPesq	:= GetNextAlias()
Local cTpNf			:= AllTrim(_oJson:GetJsonText("tipo_nf")) 
Local cChave		:= AllTrim(_oJson:GetJsonText("chave_nf")) 
Local cXml			:= ""
Local _lRet			:= .F.
Local _cDocNf		:= ""
Local _cSerieNf		:= ""
Local _cExtNf		:= ""
Local _cPropNf		:= ""

Begin Sequence

	//Função para verificar se as informações do Json são válidas
	If !ZRESTValida( _oJson , cTpNf , cChave )

		Break

	Endif

	If Select( (_cAliasPesq) ) > 0

		(_cAliasPesq)->(DbCloseArea())

	EndIf

    iF cTpNf == "S" //Se for NF de Saida
	
		// Query de busca das NFs que possuem a RG Log como transportadora
		cQuery := " SELECT SF2.R_E_C_N_O_ NREGSF2 "															+ CRLF
		cQuery += " FROM "+ RetSQLname("SF2") + " SF2 "                                                     + CRLF
		cQuery += " WHERE SF2.D_E_L_E_T_ = ' ' "                                                            + CRLF
		cQuery += "   AND SF2.F2_CHVNFE = '" + cChave + "' "												+ CRLF  // Buscar pela chave da NFs transmitida
		//cQuery += "   AND SF2.F2_TRANSP IN ('000002', '000003', '000004', '000007', '000009', '000010') "	+ CRLF  // Transportadoras que são da RG Log - Foi solicitado pelo Vinicius da RG, que tirasse, pois possuem NFs que sao transportadas por terceiros
		cQuery += " ORDER BY SF2.F2_EMISSAO DESC " 															+ CRLF
		
		cQuery := ChangeQuery(cQuery) 
		dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),_cAliasPesq,.T.,.T.)

		If (_cAliasPesq)->(Eof())

			U_ZRETMsgJson("erronf","Documento nao encontrado! Chave: " + cChave )
			Break

		EndIf

		SF2->(DbGoto((_cAliasPesq)->NREGSF2))

		_cDocNf		:= AllTrim(SF2->F2_DOC)
		_cSerieNf	:= AllTrim(SF2->F2_SERIE)

		cXml := U_ZGENXML(_cDocNf, _cSerieNf ) //U_ZCONSXML( _cDocNf, _cSerieNf, .T.) // Funcao que consulta o XML - parametros (documento, serie, .T.=NF Saida ou .F.= NF Entrada) 
		//cXML := ConsXML( cChave )

		_oJsonRet			:= JsonObject():new()
		_oJsonRet["XML"]	:= cXml
	
		_lRet := .T.

    ElseIf cTpNf == "E" //Se for NF de Entrada
	
		// Query de busca das NFs que possuem a RG Log como transportadora
		cQuery := " SELECT SF1.R_E_C_N_O_ NREGSF1 "															+ CRLF
		cQuery += " FROM "+ RetSQLname("SF1") + " SF1 "                                                     + CRLF
		cQuery += " WHERE SF1.D_E_L_E_T_ = ' ' "                                                            + CRLF
		cQuery += "   AND SF1.F1_CHVNFE = '" + cChave + "' "												+ CRLF  // Buscar pela chave da NFs transmitida
		//cQuery += "   AND SF1.F1_TRANSP IN ('000002', '000003', '000004', '000007', '000009', '000010') "	+ CRLF  // Transportadoras que são da RG Log - Foi solicitado pelo Vinicius da RG, que tirasse, pois possuem NFs que sao transportadas por terceiros      
		cQuery += " ORDER BY SF1.F1_EMISSAO DESC " 															+ CRLF
		
		cQuery := ChangeQuery(cQuery) 
		dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),_cAliasPesq,.T.,.T.)

		If (_cAliasPesq)->(Eof())

			U_ZRETMsgJson("erronf","Documento nao encontrado! Chave: " + cChave )
			Break

		EndIf

		SF1->(DbGoto((_cAliasPesq)->NREGSF1))

		_cDocNf		:= AllTrim(SF1->F1_DOC)
		_cSerieNf	:= AllTrim(SF1->F1_SERIE)
		_cExtNf		:= AllTrim(SF1->F1_EST)
		_cPropNf	:= AllTrim(SF1->F1_FORMUL) // Formulario proprio - Quando a Caoa faz a devolucao

		If _cExtNf == "EX" .OR. _cPropNf == 'S'
			cXml := U_ZGENXML(_cDocNf, _cSerieNf ) // U_ZCONSXML( _cDocNf, _cSerieNf, .F.) // Funcao que consulta o XML no TSS - parametros (documento, serie, .T.=NF Saida ou .F.= NF Entrada)
		Else
			cXML := ConsXML( cChave ) // Funcao que consulta o XML na CKOCOL - parametros (chave, documento, serie)
		EndIf

		_oJsonRet			:= JsonObject():new()
		_oJsonRet["XML"]	:= cXml
	
		_lRet := .T.

	Else
		U_ZRETMsgJson("erronf","Tipo do docimento invalido! Chave: " + cChave )
		Break
	Endif

End Sequence 

If !Empty(_cAliasPesq) .And. Select((_cAliasPesq)) <> 0

	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())

Endif

return _lRet

/*/{Protheus.doc} ZRESTValida
	Valida os dados redebidos do Json
@author     Victor Gisoldi Matos
@since      04/01/2025
@version    1.0
@param 
@type       function
/*/
Static Function ZRESTValida( _oJson , cTpNf , cChave )

Local _lRet := .F.

Default cTpNf	:= ""
Default cChave	:= ""

Begin Sequence

	//Valida o Tipo da NF
	If !(cTpNf == "S" .OR. cTpNf == "E")

		U_ZRETMsgJson("tipo_nf","O tipo de NF deve ser preenchido com 'S' (Saida), ou 'E' (Entrada) maiúsculo!")
		Break

 	Endif

	//Valida Chave da NF
	If len(cChave) <> 44

		U_ZRETMsgJson("chave_nf","Chave da Nota Fiscal inválida!")
		Break

 	Endif

	_lRet := .T.

End Sequence 

Return _lRet

/*/{Protheus.doc} ValidOJson
    Valida se os itens obrigatórios do Json estão preenchidos
@author     Victor Gisoldi Matos
@since      04/01/2025
@version    1.0
@param      nCode, numeric, descricao
@param      cMsg, characters, descricao
@type       function
/*/
Static Function ValidOJson( _oJson , _cTipo )

Local _lRet		As Logical
Local _aMens 	As Array

//Tem a função de validar os itens obrigatórios neste caso o vabeçalho ZWSRFUN.PRW
_aMens	:= U_ZVLDOBRJ( _oJson , _aRetMsg , /*_lItem*/ , /*_lTodos*/ )
_lRet	:= .T.

If Len(_aMens) > 0

  	_aMsgRet 	:= _aMens
	_lRet		:= .F.	

Endif

Return _lRet

/*/{Protheus.doc} ZREST023Msg
    Carrega Numero do Erro para retorno
@author     Victor Gisoldi Matos
@since      04/01/2025
@version    1.0
@param      _aMsg , array , descrição
@type       function

Layout que será recebido da RgLog:
{
	"tipo_nf":"S",
	"chave_nf":"52241203471344000177550050005629811437564218"
}
/*/
Static Function ZREST023Msg()

Local _aRet As Array

Begin Sequence

	_aRet := {}

	//			{ Nr Ret , Tags Json		, Item , Obrig	, Descrição								}
	Aadd(_aRet, { 100    , "ok"				, .F.  , .F.	, "Consulta realizada com sucesso"		} )

	Aadd(_aRet, { 300	 , "empresa"		, .F.  , .F.	, "Empresa nao informada"				} )
	Aadd(_aRet, { 301	 , "filial"			, .F.  , .F.	, "Filial nao informada"				} )
	Aadd(_aRet, { 302	 , "token"			, .F.  , .F.	, "Token Invalido"						} )
	Aadd(_aRet, { 303	 , "ambiente"		, .F.  , .F.	, "Nao foi possivel acessar ambiente"	} )
	Aadd(_aRet, { 304	 , "responsavel"	, .F.  , .F.	, "Não Autorizado"						} )

	Aadd(_aRet, { 400	 , "chave_nf"		, .F.  , .T.	, "Chave da NF com problemas"			} )
	Aadd(_aRet, { 401	 , "tipo_nf"		, .F.  , .T.	, "Tipo da NF com problemas"			} )

    Aadd(_aRet, { 600	 , "erronf"			, .F.  , .F.	, "Documento nao encontrado"			} )
	//Aadd(_aRet, { 601	 , "erroxml"			, .F.  , .F.	, "XML nao Localizado"			} ) //Adicionar mensagens de erro específicas para NF não encontrada, ou sem XML disponível, etc.

End Sequence

Return _aRet

/*/{Protheus.doc} ZRETJson
    Retorna Numero do Erro 
@author     Victor Gisoldi Matos
@since      04/01/2025
@version    1.0
@param      _aMsg, array, descrição
@type       function
/*/
Static Function ZRETJson(_cRefMsg, _cMsgRet, _cVar)

Local _nRet := 999
Local _nPos

Default _cMsgRet := ""

Begin Sequence

	If Type("_aRetMsg") <> "A"

		Private _aRetMsg := {}

	EndIf

	If Type("_aMsgRet") <> "A"

		Private _aMsgRet := {}

	EndIf

  	_nPos := Ascan(_aRetMsg,{|x| x[2] == _cRefMsg})

	If _nPos > 0 

		_nRet := _aRetMsg[_nPos,1]

	EndIf	

	If Empty(_cMsgRet) .and. Len(_aRetMsg[_nPos]) >= 5 .and. ValType(_aRetMsg[_nPos,5]) == "C"

		_cMsgRet := _aRetMsg[_nPos,5]+" !"

	Endif	

	Aadd(_aMsgRet, {_nRet,_cMsgRet, _cVar})

End Sequence

Return _nRet

/*/{Protheus.doc} ConsXML
	Consulta XML de NFs Nacionais, buscando na tabela CKOCOL
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 02/07/2025
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function ConsXML(cChave)
	
Local cRetXML	:= ""
Local cAls		:= GetNextAlias()
Local cQuery	:= ""


If Select(cAls) > 0

	(cAls)->(dbCloseArea())

EndIf

	// Query de busca das NFs que possuem a RG Log como transportadora
	cQuery := " SELECT CKO.R_E_C_N_O_ AS NREGCKO "					+ CRLF
	cQuery += "       , CKO.CKO_XMLRET AS XML "						+ CRLF
	cQuery += " FROM "+ RetSQLname("CKOCOL") + " CKO "				+ CRLF
	cQuery += " WHERE CKO.CKO_FILIAL = '"+FwXFilial("CKOCOL")+"' "	+ CRLF
	cQuery += "   AND CKO.CKO_CHVDOC = '" + cChave + "' "			+ CRLF  // Buscar pela chave da NFs transmitida
	cQuery += "	  AND CKO.D_E_L_E_T_ = ' ' "						+ CRLF

	cQuery := ChangeQuery(cQuery) 
	dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cAls,.T.,.T.)

	IF (cAls)->(!Eof())

		dbSelectArea("CKO")

		CKO->(dbGoto((cAls)->NREGCKO))
			
		If CKO->(Recno()) == (cAls)->NREGCKO

			cRetXML := CKO->CKO_XMLRET

		EndIF

	EndIf

("CKO")->(dbCloseArea())

Return cRetXML
