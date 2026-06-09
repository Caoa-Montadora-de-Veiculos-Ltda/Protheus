#INCLUDE "TOTVS.CH"
#Include "FWMVCDEF.CH"
#INCLUDE "RESTFUL.CH"

/*/{Protheus.doc} ZREST024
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
User Function ZREST024(_oJson, _cEmpFil, _cResp)

Local _aMsg			:= {}	As Array
Local _oJsonRet

Private _aRetMsg			As Array
Private _aMsgRet			As Array

Default _cEmpFil	:= ""
Default _cResp		:= ""

Begin Sequence

	Conout( "INICIADO FUNCIONALIDADE ZREST024 em " + DtoC(Date()) + " as " + Time() )
	_aRetMsg := ZREST024Msg()   //Carregar tabela com erros
	_aMsgRet := {}				//carregar msg de errp

	// Processa o arquivo Json 
	If ZREST024PR( @_oJson , _cEmpFil , _cResp )

		//Realiza a consulta com as informacoes do Json
		If 	ZREST024CO( _oJson , @_oJsonRet )

			U_ZRETMsgJson( "ok" ,"" , _oJsonRet)

		Else

			_aMsg := U_ZSetMsgJson()

		Endif 

	EndIf

End Sequence

IF Len( _aMsg ) == 0	//Prevensão forçar o envia da mensagem para o REST

	_aMsg := U_ZSetMsgJson()

EndIf

Conout( "FINALIZADO FUNCIONALIDADE ZREST024 em " + DtoC( Date() ) + " as " + Time() )

Return _aMsg

/*/{Protheus.doc} ZREST024PR
	Valida as informacoes do arquivo Json 
@author 	Victor Gisoldi Matos
@since 		04/01/2025
@version 	1.0
@param 		oJson
@type 		function
@ Obs		Os paremetros de token, empresa e filial serão enviados no cabeçalho reader Json
/*/
Static Function ZREST024PR( _oJson , _cEmpFil , _cResp )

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

/*/{Protheus.doc} ZREST024CO
	Realiza a consulta, conforme informacoes recebidas
@author     Victor Gisoldi Matos
@since      04/01/2025
@version    1.0
@param 
@type       function
/*/
Static Function ZREST024CO( _oJson , _oJsonRet )

Local _cAliasPesq	:= GetNextAlias()
Local cTpNf			:= AllTrim(_oJson:GetJsonText("tipo_nf")) 
Local cDtIni		:= AllTrim(_oJson:GetJsonText("data_ini"))
Local cDtFim        := AllTrim(_oJson:GetJsonText("data_fim"))
Local _lRet			:= .F.
Local _cDocNf		:= ""
Local _cSerieNf		:= ""
Local _cData
Local _cChave
Local oNota

Begin Sequence

	//Função para verificar se as informações do Json são válidas
	If !ZRESTValida( cTpNf , cDtIni, cDtFim )

		Break

	Endif

	If Select( (_cAliasPesq) ) > 0

		(_cAliasPesq)->(DbCloseArea())

	EndIf

    // Criar um array para armazenar as NFs
    _oJsonRet				:= JsonObject():new()
	_oJsonRet["Documentos"]	:= {}

    iF cTpNf == "S" //Se for NF de Saida
	
		// Query de busca das NFs que possuem a RG Log como transportadora
		cQuery := " SELECT SF2.R_E_C_N_O_ NREGSF2 "															+ CRLF
		cQuery += " FROM "+ RetSQLname("SF2") + " SF2 "                                                     + CRLF
		cQuery += " WHERE SF2.D_E_L_E_T_ = ' ' "                                                            + CRLF
		If cDtIni == cDtFim // se as datas forem iguais busca a data igual
            cQuery += "   AND SF2.F2_EMISSAO = '" + cDtIni + "' "                                           + CRLF
        Else // se forem diferentes busca entre datas
            cQuery += "   AND SF2.F2_EMISSAO >= '" + cDtIni + "' AND SF2.F2_EMISSAO <= '" + cDtfIM + "' "   + CRLF
        EndIf
		cQuery += "   AND SF2.F2_CHVNFE <> ' ' "            												+ CRLF  // Buscar os documentos que possuem chave
		// Transportadoras que são da RG Log - verificar a possibilidade de criacao de parâmetro      
		//cQuery += "   AND SF2.F2_TRANSP IN ('000002', '000003', '000004', '000007', '000009', '000010', '000013', '000014') "	+ CRLF  // Transportadoras que são da RG Log - Foi solicitado pelo Vinicius da RG, que tirasse, pois possuem NFs que sao transportadas por terceiros
		cQuery += " ORDER BY SF2.F2_EMISSAO DESC " 															+ CRLF
		
		cQuery := ChangeQuery(cQuery) 
		dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),_cAliasPesq,.T.,.T.)

		If (_cAliasPesq)->(Eof())

			U_ZRETMsgJson("erronf","Documento nao encontrado! Chave: " + cChave )
			Break

		EndIf

        (_cAliasPesq)->(DbGoTop())
        
        While (_cAliasPesq)->(!Eof())

            SF2->(DbGoto((_cAliasPesq)->NREGSF2))

            _cDocNf		:= SF2->F2_DOC
		    _cSerieNf	:= AllTrim(SF2->F2_SERIE)
            _cData      := DtoS(SF2->F2_EMISSAO)  // Converte a data para string no formato "YYYYMMDD"
            _cChave     := SF2->F2_CHVNFE
        
            // Cria o objeto JSON para cada nota fiscal
            oNota := JsonObject():New()
            oNota["Documento"]  := _cDocNf
            oNota["Serie"]      := _cSerieNf
            oNota["Data"]       := _cData
            oNota["Chave"]      := _cChave

            // Adiciona o objeto ao "array" no formato manual
            aAdd(_oJsonRet["Documentos"], oNota)
            
            (_cAliasPesq)->(Dbskip())

        EndDo
	
		_lRet := .T.

    ElseIf cTpNf == "E" //Se for NF de Entrada
	
		// Query de busca das NFs que possuem a RG Log como transportadora
		cQuery := " SELECT SF1.R_E_C_N_O_ NREGSF1 "															+ CRLF
		cQuery += " FROM "+ RetSQLname("SF1") + " SF1 "                                                     + CRLF
		cQuery += " WHERE SF1.D_E_L_E_T_ = ' ' "                                                            + CRLF
        If cDtIni == cDtFim // se as datas forem iguais busca a data igual
            cQuery += "   AND SF1.F1_EMISSAO = '" + cDtIni + "' "                                           + CRLF
        Else // se forem diferentes busca entre datas
            cQuery += "   AND SF1.F1_EMISSAO >= '" + cDtIni + "' AND SF1.F1_EMISSAO <= '" + cDtfIM + "' "   + CRLF
        EndIf 
		cQuery += "   AND SF1.F1_CHVNFE <> ' ' "            												+ CRLF  // Buscar os documentos que possuem chave
		// Transportadoras que são da RG Log - verificar a possibilidade de criacao de parâmetro      
		//cQuery += "   AND SF1.F1_TRANSP IN ('000002', '000003', '000004', '000007', '000009', '000010', '000013', '000014') "	+ CRLF  // Transportadoras que são da RG Log - Foi solicitado pelo Vinicius da RG, que tirasse, pois possuem NFs que sao transportadas por terceiros
		cQuery += " ORDER BY SF1.F1_EMISSAO DESC " 															+ CRLF
		
		cQuery := ChangeQuery(cQuery) 
		dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),_cAliasPesq,.T.,.T.)

		If (_cAliasPesq)->(Eof())

			U_ZRETMsgJson("erronf","Documentos nao encontrados! " )
			Break

		EndIf

        (_cAliasPesq)->(DbGoTop())
        
        While (_cAliasPesq)->(!Eof())

            SF1->(DbGoto((_cAliasPesq)->NREGSF1))

            _cDocNf		:= SF1->F1_DOC
		    _cSerieNf	:= AllTrim(SF1->F1_SERIE)
            _cData      := DtoS(SF1->F1_EMISSAO)  // Converte a data para string no formato "YYYYMMDD"
            _cChave     := SF1->F1_CHVNFE
        
            // Cria o objeto JSON para cada nota fiscal
            oNota := JsonObject():New()
            oNota["Documento"]  := _cDocNf
            oNota["Serie"]      := _cSerieNf
            oNota["Data"]       := _cData
            oNota["Chave"]      := _cChave

            // Adiciona o objeto ao "array" no formato manual
            aAdd(_oJsonRet["Documentos"], oNota)
            
            (_cAliasPesq)->(Dbskip())

        EndDo

        _lRet := .T.
	Else
		U_ZRETMsgJson("erronf","Tipo de documento invalido! Chave: " + cChave )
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
Static Function ZRESTValida( cTpNf , cDtIni, cDtFim )

Local _lRet := .F.

Default cTpNf	:= ""
Default cDtIni	:= ""
Default cDtFim	:= ""

Begin Sequence

	//Valida o Tipo da NF
	If !(cTpNf == "S" .OR. cTpNf == "E")

		U_ZRETMsgJson("tipo_nf","O tipo de NF deve ser preenchido com 'S' (Saida), ou 'E' (Entrada) maiúsculo!")
		Break

 	Endif

	//Valida Data Inicial
	If len(cDtIni) <> 8 .AND. Type(cDtIni) <> "C"

		U_ZRETMsgJson("data_ini","Data inicial inválida!")
		Break

 	Endif

    //Valida Data Final
	If len(cDtFim) <> 8 .AND. Type(cDtFim) <> "C"

		U_ZRETMsgJson("data_fim","Data final inválida!")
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

/*/{Protheus.doc} ZREST024Msg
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
Static Function ZREST024Msg() // PRECISA DEFINIR O QUE SERÁ RECEBIDO NO JSON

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

	Aadd(_aRet, { 400	 , "tipo_nf"		, .F.  , .T.	, "Tipo da NF com problemas"			} )
	Aadd(_aRet, { 401	 , "data_ini"		, .F.  , .T.	, "Data inicial com problemas"			} )
    Aadd(_aRet, { 402	 , "data_fim"		, .F.  , .T.	, "Data final com problemas"			} )

    Aadd(_aRet, { 600	 , "erronf"			, .F.  , .F.	, "Documentos nao encontrados"			} )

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
