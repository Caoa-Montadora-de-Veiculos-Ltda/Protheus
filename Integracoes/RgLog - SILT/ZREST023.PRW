#INCLUDE "TOTVS.CH"
#Include "FWMVCDEF.CH"
#INCLUDE "RESTFUL.CH"

/*/{Protheus.doc} ZREST023
    Processa Json
@type       User Function
@author     Victor Gisoldi Matos
@since      04/01/2025
@version    1.0
@param      param_name, param_type, param_descr
@return     return_var, return_type, return_description
@example    (examples)
@see        (links_or_references)
/*/
User Function ZREST023(_oJson, _cEmpFil, _cResp)

Local _aMsg As Array

Private _aRetMsg As Array
Private _aMsgRet As Array

Default _cEmpFil := ""
Default _cResp   := ""

Begin Sequence

	Conout( "INICIADO FUNCIONALIDADE ZREST023 em " + DtoC(Date()) + " as " + Time() )
	_aMsg 	 := {}
	_aRetMsg := ZREST023Msg()   //Carregar tabela com erros
	_aMsgRet := {}				//carregar msg de errp

	// Processa o Json
	If ZREST023PR( @_oJson , _cEmpFil , _cResp )

		_aMsg := _aMsgRet // Recebe erro de campos obrigatorios faltando no Json

	EndIf

End Sequence

IF Len( _aMsg ) == 0	//Prevensão forçar o envia da mensagem para o REST

	_aMsg := U_ZSetMsgJson()

EndIf

Conout( "FINALIZADO FUNCIONALIDADE ZREST023 em " + DtoC( Date() ) + " as " + Time() )

Return _aMsg

/*/{Protheus.doc} ZREST023PR
	Recebe Json cliente GET 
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
	
	// Valida os dados do oJson
	If !SA2->(DbSeek(FWxFilial("SA2")+_cResp))  //.And. _cResp <> STRZero(0,8)  //Deixar passar com tudo zero para validaçoes

		U_ZRETMsgJson( "responsavel" , "Nao Autorizado, Falta Cadastro" )
        Break

	Endif 	
	
	If !ValidOJson( @_oJson , ) // Valida se os itens obrigatórios do Json estão preenchidos

		Break

	EndIf
	
	//Realiza a consulta
	_lRet := ZREST023CO( _oJson , _cEmpresa , _cFilAtu , _cResp )

End Sequence

Return _lRet

/*/{Protheus.doc} ZREST023CO
	Receber dados do oJson e Consultar Saldo
@author     Victor Gisoldi Matos
@since      04/01/2025
@version    1.0
@param 
@type       function
/*/
Static Function ZREST023CO( _oJson , _cEmpresa , _cFilAtu , _cResp )

    Local _cAliasPesq	:= GetNextAlias()
	Local cTpNf			:= AllTrim(_oJson:GetJsonText("tipo_nf")) 
	Local cChave		:= AllTrim(_oJson:GetJsonText("chave_nf")) 

Begin Sequence

	//Função para retorno de códigos, verificar as informações do Json são válidas -- ALTERAR PARA OS CAMPOS QUE SERÃO RECEBIDOS DA RG LOG
	If !ZRESTValida( _oJson , cTpNf , cChave )

		_lRet := .F.
		Break

	Endif

	If Select( (_cAliasPesq) ) > 0

		(_cAliasPesq)->(DbCloseArea())

	EndIf

    // Query de busca das NFs que possuem a RG Log como transportadora
    //iF cTpNf == "Saida"
    cQuery := " SELECT SF2.F2_DOC, SF2.F2_SERIE, SF2.F2_CLIENTE, SF2.F2_LOJA, "                         + CRLF // Ajustar os campos que deseja buscar
    cQuery += " SF2.F2_VALBRUT, SF2.F2_VALMERC, SF2.F2_EMISSAO, SD2.D2_DOC, "                           + CRLF // Ajustar os campos que deseja buscar
    cQuery += " SD2.D2_SERIE, SD2.D2_CLIENTE, SD2.D2_LOJA, SD2.D2_EMISSAO, "                            + CRLF // Ajustar os campos que deseja buscar
    cQuery += " SD2.D2_ITEM, SD2.D2_COD, SD2.D2_UM, SD2.D2_QUANT, "                                     + CRLF // Ajustar os campos que deseja buscar
    cQuery += " SD2.D2_PRCVEN, SD2.D2_TOTAL "                                                           + CRLF // Ajustar os campos que deseja buscar
	cQuery += " FROM "+ RetSQLname("SF2") + " SF2 "                                                     + CRLF
    cQuery += "     JOIN "+ RetSQLname("SD2") + " SD2 "                                                 + CRLF
    cQuery += "         ON SD2.D2_FILIAL = SF2.F2_FILIAL "                                              + CRLF
    cQuery += "         AND SD2.D2_DOC = SF2.F2_DOC "                                                   + CRLF
    cQuery += "         AND SD2.D2_SERIE = SF2.F2_SERIE "                                               + CRLF
    cQuery += "         AND SD2.D2_CLIENTE = SF2.F2_CLIENTE "                                           + CRLF
    cQuery += "         AND SD2.D2_LOJA = SF2.F2_LOJA "                                                 + CRLF
    cQuery += "         AND SD2.D_E_L_E_T_ = ' ' "                                                      + CRLF
    cQuery += " WHERE SF2.D_E_L_E_T_ = ' ' "                                                            + CRLF
    cQuery += "   AND SF2.F2_FILIAL = '" + xFilial('SF2') + "' "                                        + CRLF
    //cQuery += "   AND SF2.F2_DOC = '" + cDoc + "' "                                                   + CRLF  // Caso seja necessário filtrar por um documento específico
    //cQuery += "   AND SF2.F2_SERIE = '" + cSerie + "' "                                               + CRLF  // Caso seja necessário filtrar por uma série específica
    //cQuery += "   AND SF2.F2_CLIENTE = '" + cCliente + "' "                                           + CRLF  // Caso seja necessário filtrar por um cliente específico
    //cQuery += "   AND SF2.F2_LOJA = '" + cLoja + "' "                                                 + CRLF  // Caso seja necessário filtrar por uma loja específica
    //F2_EMISSAO
    //F2_EST
    cQuery += "   AND SF2.F2_CHVNFE = '" + cChave + "' "                                                            + CRLF  // Caso queiram buscar todas as NFs transmitidas
    cQuery += "   AND SF2.F2_TRANSP IN ('000002', '000003', '000004', '000007', '000009', '000010') "   + CRLF  // Transportadoras que são da RG Log         
 
	cQuery += CRLF + " ORDER BY SF2.F2_EMISSAO DESC " 
    
    cQuery := ChangeQuery(cQuery) 
    dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),_cAliasPesq,.T.,.T.)
    dbSelectArea(_cAliasPesq)

	If (_cAliasPesq)->(!Eof())

		lRet := .T.

		// Nome do XML da nota
    	cFile := "DANFE_"+AllTrim((_cAliasPesq)->F2_DOC)+Dtos(MSDate())+StrTran(Time(),":","")

		// https://terminaldeinformacao.com/2016/11/01/exemplo-de-manipulacao-de-xml-advpl/
    	oxml := xmlparserfile(cfile, creplace, cerror, cwarning)

	Else

		U_ZRETMsgJson("erro","Documento nao encontrado! Chave: " + cChave )
		lRet := .F.

	EndIf

    // Aqui iremos criar a estrutura de retorno do Json - Conforme exemplo abaixo
	
	/*

	If (_cAliasPesq)->(!Eof())
		//VVP->((_cAliasPesq)->NREGVVP)
		_nValTab := (_cAliasPesq)->VALTAB
		_nValIcm := (_cAliasPesq)->BASEST
		ZRETJson( "ok" , "cdmodvei"	  	 , _cModelo   )
		ZRETJson( "ok" , "cdsegmod"	  	 , _cSegmento )
		ZRETJson( "ok" , "anofabricacao" , _cAnoFab   )
		ZRETJson( "ok" , "anomodelo"	 , _cAnoMod   )
		ZRETJson( "ok" , "valortabela"	 , _nValTab	  )
		ZRETJson( "ok" , "baseicms"	 	 , _nValIcm	  )
	EndIf

    */

	(_cAliasPesq)->(DbCloseArea())

End Sequence 

return _lRet

/*/{Protheus.doc} ZRESTValida
	Valida os dados redebidos do Json
@author     Victor Gisoldi Matos
@since      04/01/2025
@version    1.0
@param 
@type       function
/*/
Static Function ZRESTValida( _oJson , cTpNf , cChave ) // PRECISA DEFINIR O QUE SERÁ RECEBIDO NO JSON

Local _lRet As Logical

Default cTpNf	:= ""
Default cChave	:= ""
Default _cAnoFab	:= ""
Default _cAnoMod	:= ""

Begin Sequence

	_lRet := .T.
/*
	//Valida o código do modelo
	If len(cTpNf) > 30 //.OR. !VldMod(cTpNf)
		U_ZRETMsgJson("cdmodvei","Código do modelo vazio, ou inválido: " + _cModelo )
		_lRet := .F.
		Break
 	Endif

	//Valida o segmento
	If len(_cSegmento) > 15 .OR. !VldSeg(_cSegmento)
		U_ZRETMsgJson("cdsegmod","Código do Segmento vazio, ou inválido: " + _cSegmento )
		_lRet := .F.
		Break
 	Endif

	//Valida o Ano de Fabricacao
	If len(_cAnoFab) <> 4 .OR. !IsNumeric(_cAnoFab)
		U_ZRETMsgJson("anofabricacao","Ano de Fabricacao vazio, ou inválido: " + _cAnoFab )
		_lRet := .F.
		Break
 	Endif

	//Valida o Ano do Modelo
	If len(_cAnoMod) <> 4 .OR. !IsNumeric(_cAnoMod)
		U_ZRETMsgJson("anomodelo","Ano do Modelo vazio, ou inválido: " + _cAnoMod )
		_lRet := .F.
		Break
 	Endif
*/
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

Layout que será recebido da Autoware:
{
   "cdmodvei":"T17W5L4FP",
   "cdsegmod":"C755TRYBLP",
   "anofabricacao":"2024",
   "anomodelo":"2025"
}
/*/
Static Function ZREST023Msg() // PRECISA DEFINIR O QUE SERÁ RECEBIDO NO JSON

Local _aRet As Array

Begin Sequence

	_aRet := {}

	//			{ Nr Ret , Tags Json	   , Item ,	Obrig ,	Descrição	
	Aadd(_aRet, { 100    , "ok"			   , .F.  , .F.	  , "Consulta realizada com sucesso"	 } )

	Aadd(_aRet, { 300	 , "empresa"	   , .F.  , .F.   , "Empresa nao informada"				 } )
	Aadd(_aRet, { 301	 , "filial"		   , .F.  , .F.   , "Filial nao informada"				 } )
	Aadd(_aRet, { 302	 , "token"		   , .F.  , .F.   , "Token Invalido"					 } )
	Aadd(_aRet, { 303	 , "ambiente"	   , .F.  , .F.   , "Nao foi possivel acessar ambiente"  } )
	Aadd(_aRet, { 304	 , "responsavel"   , .F.  , .F.   , "Não Autorizado"					 } )

	Aadd(_aRet, { 400	 , "chave_nf"	   , .F.  , .T.   , "Chave da NF com problemas"	 		 } )
	Aadd(_aRet, { 401	 , "tipo_nf"	   , .F.  , .T.   , "Tipo da NF com problemas"	 		 } )
	//Aadd(_aRet, { 401	 , "cdsegmod"	   , .F.  , .T.   , "Segmento do veículo com problemas"  } )
	//Aadd(_aRet, { 402	 , "anofabricacao" , .F.  , .T.   , "Ano de Fabricacao com problemas"	 } )
	//Aadd(_aRet, { 403	 , "anomodelo" 	   , .F.  , .T.   , "Ano de Fabricacao com problemas"	 } )

    Aadd(_aRet, { 600	 , "erro"       , .F.  , .T.   , "Documento nao encontrado" } )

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
