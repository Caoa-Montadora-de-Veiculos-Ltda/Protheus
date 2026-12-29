#INCLUDE "TOTVS.CH"
#INCLUDE "PROTHEUS.CH"
#INCLUDE "RESTFUL.CH"
#INCLUDE "PARMTYPE.CH"
#INCLUDE "TOPCONN.CH"

#DEFINE ENTER	CHR(13) + CHR(10)

/*

WebService para integracao com Autoware CAOA - Protheus
@type function
@version 1.0 
@author Eduardo Amaral
@since 23/04/2025

*/


USER FUNCTION ZCAOAAPIAW()
RETURN

WSRESTFUL CAOAAW  DESCRIPTION "Serviço REST para Manutenção Contas a Pagar - Protheus CAOA" FORMAT 'application/json'

	//Rest CAOA: https://187.94.49.231:8400/rest01/

	//url base: http://localhost:8080/rest	| https://187.94.49.231:8400/rest01/
	//path : /caoaaw/v1/contaspagar

	WSMETHOD POST	ID1	DESCRIPTION "Inclusao de Titulos do Contas a Pagar" 			WSSYNTAX "v1/contaspagar" PATH "v1/contaspagar" PRODUCES APPLICATION_JSON
	
	WSMETHOD PUT	ID2	DESCRIPTION "Alteração/Estorno de Titulos do Contas a Pagar" 	WSSYNTAX "v1/contaspagar" PATH "v1/contaspagar" PRODUCES APPLICATION_JSON
	
	WSMETHOD DELETE	ID3	DESCRIPTION "Exclusao de Titulos do Contas a Pagar" 			WSSYNTAX "v1/contaspagar" PATH "v1/contaspagar" PRODUCES APPLICATION_JSON

	WSMETHOD GET	ID4	DESCRIPTION "Consulta de Status Titulos do Contas a Pagar" 		WSSYNTAX "v1/contaspagar" PATH "v1/contaspagar" PRODUCES APPLICATION_JSON


END WSRESTFUL

//METODO POST PARA INCLUSAO DE TITULOS
WSMETHOD POST ID1 WSRECEIVE WSSERVICE CAOAAW

	Local cJson    	:= ::GetContent()
	Local oJson    	:= NIL
	Local oJsonBody := JsonObject():New()	
	Local cTenantId := ::GetHeader('tenantid')
	Local cOrigin  	:= ::GetHeader('origem')
	Local nIDInt 	:= fProxID()
	Local aIncTit	:= {}

	//variaveis de controle de retorno
	Private cStatus	:= ""
	Private cTipo	:= "INCLUIR_TITULO_PAG"
	Private cMsg	:= ""
	Private cID		:= ""
	Private cEmpFil	:= ""

	//json de retorno
	Private oJsonRet := JsonObject():New()	

	::SetContentType("application/json")

	FWJSonSerialize(cJson, @oJson)

	//OBJETO JSON COM DADOS ENVIADOS NO CORPO
	oJsonBody:fromJson(cJson)


	//VALIDACAO DA FILIAL ENVIADA.
	If Empty(Alltrim(cTenantId)) .or. ( ValType(cTenantId) == "U" ) .OR. ( cTenantId == Nil )
		
		cStatus := "Erro"
		cMsg 	:= "TenantID não informado no HEADER."

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )
	
	Endif


	//VALIDACAO DA ORIGEM DO HEADER
	If (Alltrim(cOrigin) != "Autoware")

		cStatus := "Erro"
		cMsg 	:= "Origem requisição informado incorretamente no HEADER."
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )
		
	EndIf


	//BODY JSON VAZIO
	If Empty(cJson)
		
		cStatus := "Erro"
		cMsg 	:= "Conteúdo JSON não enviado na requisição. (Body Vazio)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )

	Endif


	//ESTRUTURA BODY JSON ENVIADO INVALIDO
	If Valtype(oJsonBody["DADOS"]) != "J"

		cStatus := "Erro"
		cMsg 	:= "Corpo Enviado invalido. (Estrutura Json Body)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )

	ENDIF

	//valida body enviado.
	IF fValidBody(oJsonBody,cTenantId) = .F.
	
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )

	ENDIF

	//VALIDA TITULO DUPLICADO/JA INSERIDO
	IF fTitDupl(oJsonBody,cTenantId,"",1) = .F.
	
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )

	ENDIF


	/* A PARTIR DAQUI TUDO OK SEGUIR COM INCLUSAO DO TITULO E TABELA MURO */
	
	// 3 - Inclusao, 4 - Alteração, 5 - Exclusão
	aIncTit := U_ZTITAW(oJsonBody,nIDInt,0,3)	//BODY | ID INTEGRA | ID HEADER INTEGRA | OPCAO EXECAUTO


	//VERIFICA SE O TITULO FOI INSERIDO CORRETAMENTE.
	If aIncTit[1,1] = .T.
		
		//Grava o retorno na tabela muro
		U_ZMUROAW(oJsonBody,cTipo,"I",nIDInt,"",cTenantId,cJson,aIncTit[1,2])

		cStatus := "OK"
		cMsg 	:= aIncTit[1,2]
		cID 	:= Alltrim(Str(nIDInt,12))
		cEmpFil := cTenantId

		cMsg := FwNoAccent(cMsg)
		//cMsg := Strtran( StrTran( Strtran( StrTran( cMsg    ,CHR(13)    ,"")    ,CHR(10)    ,"")    ,"'"    ,"")    ,'"'    ,"")
		//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg   ,"/"    ,"")    ,"["    ,"")    ,"]"    ,"")    ,"{"    ,"")    ,"}"    ,"" )
		//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg , ":" ,"")    ,"%"    ,"") , "$",""),"-","" ) ,"<"    ,"")

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(200)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)

	Else

		//Grava o retorno na tabela muro
		U_ZMUROAW(oJsonBody,cTipo,"E",nIDInt,"",cTenantId,cJson,aIncTit[1,2])

		cStatus := "Erro"
		cMsg 	:= aIncTit[1,2]
		cEmpFil := cTenantId

		cMsg := FwNoAccent(cMsg)
		//cMsg := Strtran( StrTran( Strtran( StrTran( cMsg    ,CHR(13)    ,"")    ,CHR(10)    ,"")    ,"'"    ,"")    ,'"'    ,"")
		//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg   ,"/"    ,"")    ,"["    ,"")    ,"]"    ,"")    ,"{"    ,"")    ,"}"    ,"" )
		//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg , ":" ,"")    ,"%"    ,"") , "$",""),"-","" ) ,"<"    ,"")

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return(.F.)

	ENDIF

Return .T.

//METODO PUT PARA ALTERACAO E ESTORNO DE TITULOS
WSMETHOD PUT ID2 WSRECEIVE WSSERVICE CAOAAW

	Local cJson    	:= ::GetContent()
	Local oJson    	:= NIL
	Local oJsonBody := JsonObject():New()	
	Local cTenantId := ::GetHeader('tenantid')
	Local cOrigin  	:= ::GetHeader('origem')
	Local cHeaderID	:= ::GetHeader('idint')
	Local cTpInt	:= ::GetHeader('tpint')
	Local nIDInt 	:= fProxID()
	Local aIncTit	:= {}

	//variaveis de controle de retorno
	Private cStatus	:= ""
	Private cTipo	:= "ALTERAR_TITULO_PAG"
	Private cMsg	:= ""
	Private cID		:= ""
	Private cEmpFil	:= ""

	//json de retorno
	Private oJsonRet := JsonObject():New()	

	::SetContentType("application/json")

	FWJSonSerialize(cJson, @oJson)

	//OBJETO JSON COM DADOS ENVIADOS NO CORPO
	oJsonBody:fromJson(cJson)


	//VALIDACAO DA FILIAL ENVIADA.
	If Empty(Alltrim(cTenantId)) .or. ( ValType(cTenantId) == "U" ) .OR. ( cTenantId == Nil )
		
		cStatus := "Erro"
		cMsg 	:= "TenantID não informado no HEADER."

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )
	
	Endif


	//VALIDACAO DA ORIGEM DO HEADER
	If (Alltrim(cOrigin) != "Autoware")

		cStatus := "Erro"
		cMsg 	:= "Origem requisição informado incorretamente no HEADER."
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )
		
	EndIf

	//VALIDACAO DO ID DE INTEGRACAO DO HEADER
	If Empty(Alltrim(cHeaderID)) .or. ( ValType(cHeaderID) == "U" ) .OR. ( cHeaderID == Nil )

		cStatus := "Erro"
		cMsg 	:= "Id de Integracao nao enviado no HEADER."
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )
		
	EndIf


	//VALIDACAO DO ID DE INTEGRACAO DO HEADER
	If Empty(Alltrim(cTpInt)) .or. ( ValType(cTpInt) == "U" ) .OR. ( cTpInt == Nil )

		cStatus := "Erro"
		cMsg 	:= "Tipo de integração nao enviado no HEADER."
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )
		
	EndIf

	//BODY JSON VAZIO
	If Empty(cJson)
		
		cStatus := "Erro"
		cMsg 	:= "Conteúdo JSON não enviado na requisição. (Body Vazio)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )

	Endif

	//ESTRUTURA BODY JSON ENVIADO INVALIDO
	If Valtype(oJsonBody["DADOS"]) != "J"

		cStatus := "Erro"
		cMsg 	:= "Corpo Enviado invalido. (Estrutura Json Body)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )

	ENDIF

	//valida body enviado.
	IF fValidBody(oJsonBody,cTenantId) = .F.
	
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )

	ENDIF

	//VALIDA TITULO DUPLICADO/JA INSERIDO/TITULOS COM BAIXAS/ID ENVIADO NO HEADER
	IF fTitDupl(oJsonBody,cTenantId,cHeaderID,IF(Alltrim(cTpInt)="E",3,2)) = .F.

		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )


	ENDIF

	/* A PARTIR DAQUI TUDO OK SEGUIR COM ALTERACAO DO TITULO E TABELA MURO */
	IF Alltrim(cTpInt) = "E"	// A = ALTERACAO | E = ESTORNO 
		// 3 - Inclusao, 4 - Alteração, 5 - Exclusão, 6 - ESTORNO
		aIncTit := U_ZTITAW(oJsonBody,nIDInt,cHeaderID,6)	//BODY | ID INTEGRA | ID HEADER INTEGRA | OPCAO EXECAUTO
	ELSE
		// 3 - Inclusao, 4 - Alteração, 5 - Exclusão, 6 -ESTORNO
		aIncTit := U_ZTITAW(oJsonBody,nIDInt,cHeaderID,4)	//BODY | ID INTEGRA | ID HEADER INTEGRA | OPCAO EXECAUTO
	ENDIF

	//VERIFICA SE O TITULO FOI INSERIDO CORRETAMENTE.
	If aIncTit[1,1] = .T.
		
		//Grava o retorno na tabela muro
		U_ZMUROAW(oJsonBody,cTipo,"I",nIDInt,cHeaderID,cTenantId,cJson,aIncTit[1,2])

		cStatus := "OK"
		cMsg 	:= aIncTit[1,2]
		cID 	:= cHeaderID
		cEmpFil := cTenantId

		cMsg := FwNoAccent(cMsg)
		//cMsg := Strtran( StrTran( Strtran( StrTran( cMsg    ,CHR(13)    ,"")    ,CHR(10)    ,"")    ,"'"    ,"")    ,'"'    ,"")
		//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg   ,"/"    ,"")    ,"["    ,"")    ,"]"    ,"")    ,"{"    ,"")    ,"}"    ,"" )
		//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg , ":" ,"")    ,"%"    ,"") , "$",""),"-","" ) ,"<"    ,"")

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(200)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)

	Else

		//Grava o retorno na tabela muro
		U_ZMUROAW(oJsonBody,cTipo,"E",nIDInt,cHeaderID,cTenantId,cJson,aIncTit[1,2])

		cStatus := "Erro"
		cMsg 	:= aIncTit[1,2]
		cEmpFil := cTenantId

		cMsg := FwNoAccent(cMsg)
		//cMsg := Strtran( StrTran( Strtran( StrTran( cMsg    ,CHR(13)    ,"")    ,CHR(10)    ,"")    ,"'"    ,"")    ,'"'    ,"")
		//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg   ,"/"    ,"")    ,"["    ,"")    ,"]"    ,"")    ,"{"    ,"")    ,"}"    ,"" )
		//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg , ":" ,"")    ,"%"    ,"") , "$",""),"-","" ) ,"<"    ,"")

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return(.F.)

	ENDIF


Return .T.

//METODO DELETE PARA EXCLUSAO DE TITULOS
WSMETHOD DELETE ID3 WSRECEIVE WSSERVICE CAOAAW
	
	Local cJson    	:= ::GetContent()
	Local oJsonBody := JsonObject():New()	
	Local cTenantId := ::GetHeader('tenantid')
	Local cOrigin  	:= ::GetHeader('origem')
	Local cHeaderID	:= ::GetHeader('idint')
	Local aIncTit	:= {}

	//variaveis de controle de retorno
	Private cStatus	:= ""
	Private cTipo	:= "EXCLUIR_TITULO_PAG"
	Private cMsg	:= ""
	Private cID		:= ""
	Private cEmpFil	:= ""

	//json de retorno
	Private oJsonRet := JsonObject():New()	

	//VALIDACAO DA FILIAL ENVIADA.
	If Empty(Alltrim(cTenantId)) .or. ( ValType(cTenantId) == "U" ) .OR. ( cTenantId == Nil )
		
		cStatus := "Erro"
		cMsg 	:= "TenantID não informado no HEADER."

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )
	
	Endif


	//VALIDACAO DA ORIGEM DO HEADER
	If (Alltrim(cOrigin) != "Autoware")

		cStatus := "Erro"
		cMsg 	:= "Origem requisição informado incorretamente no HEADER."
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )
		
	EndIf

	//VALIDACAO DO ID DE INTEGRACAO DO HEADER
	If Empty(Alltrim(cHeaderID)) .or. ( ValType(cHeaderID) == "U" ) .OR. ( cHeaderID == Nil )

		cStatus := "Erro"
		cMsg 	:= "Id de Integracao nao enviado no HEADER."
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )
		
	EndIf


	//VALIDA TITULO DUPLICADO/JA INSERIDO/TITULOS COM BAIXAS/ID ENVIADO NO HEADER
	IF fTitDupl(oJsonBody,cTenantId,cHeaderID,2) = .F.

		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )

	ENDIF

	/* A PARTIR DAQUI TUDO OK SEGUIR COM ALTERACAO DO TITULO E TABELA MURO */

	// 3 - Inclusao, 4 - Alteração, 5 - Exclusão
	aIncTit := U_ZTITAW(oJsonBody,0,cHeaderID,5)	//BODY | ID INTEGRA | ID HEADER INTEGRA | OPCAO EXECAUTO


	//VERIFICA SE O TITULO FOI INSERIDO CORRETAMENTE.
	If aIncTit[1,1] = .T.
		
		//Grava o retorno na tabela muro
		U_ZMUROAW(oJsonBody,cTipo,"I",0,cHeaderID,cTenantId,cJson,aIncTit[1,2])

		cStatus := "OK"
		cMsg 	:= aIncTit[1,2]
		cID 	:= cHeaderID
		cEmpFil := cTenantId

		cMsg := FwNoAccent(cMsg)
		//cMsg := Strtran( Strtran( Strtran( Strtran( cMsg    ,CHR(13)    ,"")    ,CHR(10)    ,"")    ,"'"    ,"")    ,'"'    ,"")
		//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg   ,"/"    ,"")    ,"["    ,"")    ,"]"    ,"")    ,"{"    ,"")    ,"}"    ,"" )
		//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg , ":" ,"")    ,"%"    ,"") , "$",""),"-","" ) ,"<"    ,"")

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(200)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)

	Else

		//Grava o retorno na tabela muro
		U_ZMUROAW(oJsonBody,cTipo,"E",0,cHeaderID,cTenantId,cJson,aIncTit[1,2])

		cStatus := "Erro"
		cMsg 	:= aIncTit[1,2]
		cEmpFil := cTenantId

		cMsg := FwNoAccent(cMsg)
		//cMsg := Strtran( Strtran( Strtran( Strtran( cMsg    ,CHR(13)    ,"")    ,CHR(10)    ,"")    ,"'"    ,"")    ,'"'    ,"")
		//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg   ,"/"    ,"")    ,"["    ,"")    ,"]"    ,"")    ,"{"    ,"")    ,"}"    ,"" )
		//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg , ":" ,"")    ,"%"    ,"") , "$",""),"-","" ) ,"<"    ,"")

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return(.F.)

	ENDIF

Return .T.

//METODO GET PARA CONSULTA DE STATUS DE TITULOS
WSMETHOD GET ID4 WSRECEIVE WSSERVICE CAOAAW
	
	Local cJson    	:= ::GetContent()
	Local oJson    	:= NIL
	Local oJsonBody := JsonObject():New()	

	Local cTenantId := ::GetHeader('tenantid')
	Local cOrigin  	:= ::GetHeader('origem')
	Local cHeaderID	:= ::GetHeader('idint')

	//variaveis de controle de retorno
	Private cStatus	:= ""
	Private cTipo	:= "CONSULTAR_TITULO_PAG"
	Private cMsg	:= ""
	Private cID		:= ""
	Private cEmpFil	:= ""

	//json de retorno
	Private oJsonRet := JsonObject():New()	

	FWJSonSerialize(cJson, @oJson)

	//OBJETO JSON COM DADOS ENVIADOS NO CORPO
	oJsonBody:fromJson(cJson)

	IF cHeaderID == Nil
		cHeaderID := ""
	Endif

	IF cJson == Nil
		cJson := ""
	Endif

	//VALIDACAO DA FILIAL ENVIADA.
	If Empty(Alltrim(cTenantId)) .or. ( ValType(cTenantId) == "U" ) .OR. ( cTenantId == Nil )
		
		cStatus := "Erro"
		cMsg 	:= "TenantID não informado no HEADER."

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )
	
	Endif

	//VALIDACAO DA ORIGEM DO HEADER
	If (Alltrim(cOrigin) != "Autoware")

		cStatus := "Erro"
		cMsg 	:= "Origem requisição informado incorretamente no HEADER."
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )
		
	EndIf

	//VALIDACAO DO ID DE INTEGRACAO DO HEADER OU JSON BODY VAZIO
	If Empty(Alltrim(cHeaderID+cJson)) .or. ( ValType(cHeaderID+cJson) == "U" ) .OR. ( cHeaderID+cJson == Nil )

		cStatus := "Erro"
		cMsg 	:= "Id de Integracao (Header) ou Body vazio. Favor preecher ID header ou Body (Filial + Ttitulo + Cnpj) "
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return( .F. )


	EndIf

	/* A PARTIR DAQUI TUDO OK SEGUIR COM A CONSULTA DO TITULO */
	fGetTitulo(cHeaderID,oJsonBody,cTenantId)
	::SetStatus(200)
	::SetContentType(APPLICATION_JSON)
	::SetResponse( FWJSonSerialize(oJsonRet) )
	FreeObj(oJsonRet)


Return .T.


//Funcao responsavel por montar o json de retorno
Static Function fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

	oJsonRet["Status"] 	 		:= EncodeUtf8(cStatus)
	oJsonRet["Tipo"] 	 		:= EncodeUtf8(cTipo)
	oJsonRet["Mensagem"] 		:= EncodeUtf8(cMsg)
	oJsonRet["ID"] 		 		:= EncodeUtf8(cID)
	oJsonRet["Empresa/Filial"] 	:= EncodeUtf8(cEmpFil)

Return

//VALIDACAO DO BODY ENVIADO (CAMPOS | FORNECEDORES CADASTRADOS)
Static Function fValidBody(oJsonBody,cTenantId)

	//Local cQryZE8
	//Local cAliasZE8 := GetNextAlias()

	IF Empty(Alltrim(oJsonBody["DADOS"]["FILIAL"])) .OR. ( oJsonBody["DADOS"]["FILIAL"] == Nil )
		
		cStatus := "Erro"
		cMsg 	:= "Estrutura invalida. (FILIAL)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)

	ENDIF

	IF Empty(Alltrim(oJsonBody["DADOS"]["NUMERO"])) .OR. ( oJsonBody["DADOS"]["NUMERO"] == Nil )
		
		cStatus := "Erro"
		cMsg 	:= "Estrutura invalida. (NUMERO)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)

	ENDIF

	IF Empty(Alltrim(oJsonBody["DADOS"]["CNPJFOR"])) .OR. ( oJsonBody["DADOS"]["CNPJFOR"] == Nil )
		
		cStatus := "Erro"
		cMsg 	:= "Estrutura invalida. (CNPJFOR)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
		
		Return(.F.)

	ENDIF

	IF Empty(Alltrim(oJsonBody["DADOS"]["EMISSAO"])) .OR. ( oJsonBody["DADOS"]["EMISSAO"] == Nil )
		
		cStatus := "Erro"
		cMsg 	:= "Estrutura invalida. (EMISSAO)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)

	ENDIF

	IF Empty(Alltrim(oJsonBody["DADOS"]["VENCIMENTO"])) .OR. ( oJsonBody["DADOS"]["VENCIMENTO"] == Nil )
		
		cStatus := "Erro"
		cMsg 	:= "Estrutura invalida. (VENCIMENTO)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)

	ENDIF

	IF Empty(Alltrim(oJsonBody["DADOS"]["VENCREAL"])) .OR. ( oJsonBody["DADOS"]["VENCREAL"] == Nil )
		
		cStatus := "Erro"
		cMsg 	:= "Estrutura invalida. (VENCREAL)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)

	ENDIF

	IF oJsonBody["DADOS"]["VALOR"] <= 0 .OR. ( oJsonBody["DADOS"]["VALOR"] == Nil )
		
		cStatus := "Erro"
		cMsg 	:= "Estrutura invalida. (VALOR)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)

	ENDIF

	IF Empty(Alltrim(oJsonBody["DADOS"]["CONTACONTABIL"])) .OR. ( oJsonBody["DADOS"]["CONTACONTABIL"] == Nil )
		
		cStatus := "Erro"
		cMsg 	:= "Estrutura invalida. (CONTACONTABIL)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)

	ENDIF

	IF Empty(Alltrim(oJsonBody["DADOS"]["CENTROCUSTO"])) .OR. ( oJsonBody["DADOS"]["CENTROCUSTO"] == Nil )
		
		cStatus := "Erro"
		cMsg 	:= "Estrutura invalida. (CENTROCUSTO)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)

	ENDIF

	IF Empty(Alltrim(oJsonBody["DADOS"]["CLASSEVALOR"])) .OR. ( oJsonBody["DADOS"]["CLASSEVALOR"] == Nil )
		
		cStatus := "Erro"
		cMsg 	:= "Estrutura invalida. (CLASSEVALOR)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)

	ENDIF

	IF Empty(Alltrim(oJsonBody["DADOS"]["ITEMCONTABIL"])) .OR. ( oJsonBody["DADOS"]["ITEMCONTABIL"] == Nil )
		
		cStatus := "Erro"
		cMsg 	:= "Estrutura invalida. (ITEMCONTABIL)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)

	ENDIF

	IF Empty(Alltrim(oJsonBody["DADOS"]["TIPOSAP"])) .OR. ( oJsonBody["DADOS"]["TIPOSAP"] == Nil )
		
		cStatus := "Erro"
		cMsg 	:= "Estrutura invalida. (TIPOSAP)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)

	ENDIF

	IF Empty(Alltrim(oJsonBody["DADOS"]["ATRIBUICAO"])) .OR. ( oJsonBody["DADOS"]["ATRIBUICAO"] == Nil )

		cStatus := "Erro"
		cMsg 	:= "Estrutura invalida. (ATRIBUICAO)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)

	ENDIF

	IF Empty(Alltrim(oJsonBody["DADOS"]["SISTEMAORIGEM"])) .OR. ( oJsonBody["DADOS"]["SISTEMAORIGEM"] == Nil )

		cStatus := "Erro"
		cMsg 	:= "Estrutura invalida. (SISTEMAORIGEM)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)

	ENDIF

	IF Empty(Alltrim(oJsonBody["DADOS"]["DTHRLEGADO"])) .OR. ( oJsonBody["DADOS"]["DTHRLEGADO"] == Nil )

		cStatus := "Erro"
		cMsg 	:= "Estrutura invalida. (DTHRLEGADO)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)

	ENDIF

	IF Empty(Alltrim(oJsonBody["DADOS"]["USERLEGADO"])) .OR. ( oJsonBody["DADOS"]["USERLEGADO"] == Nil )

		cStatus := "Erro"
		cMsg 	:= "Estrutura invalida. (USERLEGADO)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)

	ENDIF

	IF Empty(Alltrim(oJsonBody["DADOS"]["CHASSI"])) .OR. ( oJsonBody["DADOS"]["CHASSI"] == Nil )

		cStatus := "Erro"
		cMsg 	:= "Estrutura invalida. (CHASSI)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)

	ENDIF
	

	IF Empty(Alltrim(oJsonBody["DADOS"]["PLACA"])) .OR. ( oJsonBody["DADOS"]["PLACA"] == Nil )

		cStatus := "Erro"
		cMsg 	:= "Estrutura invalida. (PLACA)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)

	ENDIF


	/* ------------- VALIDACAO FORNECEDOR ------------- */
	DbSelectArea("SA2")
	SA2->(DbSetOrder(3))
	// INDICE - A2_FILIAL+A2_CGC
	SA2->(DbSeek(xFilial("SA2")+oJsonBody["DADOS"]["CNPJFOR"]))

	//VERIFICA SE O FORNECEDOR EXISTE
	IF SA2->(Eof())

		cStatus := "Erro"
		cMsg 	:= "Fornecedor nao Cadastrado."
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)
	
	Endif

	SA2->(DbCloseArea())

	/* ------------- VALIDACAO TIPOSAP (ZE8) ------------- */
	DbSelectArea("ZE8")
	ZE8->(DbSetOrder(1))
	ZE8->(DbSeek(xFilial("ZE8")+oJsonBody["DADOS"]["TIPOSAP"]))

	//VERIFICA SE O FORNECEDOR EXISTE
	IF ZE8->(Eof())

		cStatus := "Erro"
		cMsg 	:= "Tipo SAP CAOA nao cadastrado."
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)

	ENDIF

	ZE8->(DbCloseArea())
	
	/*
	cQryZE8 := " SELECT  "		
	cQryZE8 += " ZE8.R_E_C_N_O_ AS ZE8RECNO "
	cQryZE8 += " FROM " + RetSqlName("ZE8") + " ZE8 "
	cQryZE8 += " WHERE 1=1 "
	cQryZE8 += " AND ZE8.D_E_L_E_T_ = ' ' "
	cQryZE8 += " AND ZE8.ZE8_CODIGO = '"+oJsonBody["DADOS"]["TIPOSAP"]+"' "

	TCQUERY cQryZE8 NEW ALIAS (cAliasZE8)

	//verifica se o TIPOSAP existe
	If (cAliasZE8)->(EoF())

		cStatus := "Erro"
		cMsg 	:= "Tipo SAP CAOA nao cadastrado."
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)

	ENDIF
	
	(cAliasZE8)->(DbCloseArea())
	*/

Return .T.

//VALIDACAO DO TITULO (SE ELE EXISTE OU NAO)
Static Function fTitDupl(oJsonBody,cTenantId,cHeaderID,nOpcao)

	Local cQrySE2	:= ""
	Local cAliasSE2 := GetNextAlias()
	Local cCodFor	:= ""
	Local cLojaFor	:= ""
	Local cPrefixo  := GetMV("MV_PREFAW")
	Local cTipoDoc  := GetMV("MV_TPDOCAW")

	//INCLUSAO
	IF nOpcao = 1

		DbSelectArea("SA2")
		SA2->(DbSetOrder(3))
		// INDICE - A2_FILIAL+A2_CGC
		SA2->(DbSeek(xFilial("SA2")+oJsonBody["DADOS"]["CNPJFOR"]))

		//VERIFICA SE O FORNECEDOR EXISTE
		IF SA2->(!Eof())

			cCodFor  := SA2->A2_COD
			cLojaFor := SA2->A2_LOJA
		
		Endif

		SA2->(DbCloseArea())

		IF !Empty(cCodFor)

			cQrySE2 := " SELECT  "		
			cQrySE2 += " SE2.R_E_C_N_O_ AS SE2RECNO "
			cQrySE2 += " FROM " + RetSqlName("SE2") + " SE2 "
			cQrySE2 += " WHERE 1=1 "
			cQrySE2 += " AND SE2.D_E_L_E_T_ = ' ' "
			cQrySE2 += " AND SE2.E2_FILIAL 	= '"+oJsonBody["DADOS"]["FILIAL"]+"' "
			cQrySE2 += " AND SE2.E2_PREFIXO = '"+cPrefixo+"' "
			cQrySE2 += " AND SE2.E2_NUM 	= '"+oJsonBody["DADOS"]["NUMERO"]+"' "
			cQrySE2 += " AND SE2.E2_PARCELA = '01' "
			cQrySE2 += " AND SE2.E2_TIPO 	= '"+cTipoDoc+"' "
			cQrySE2 += " AND SE2.E2_FORNECE = '"+cCodFor+"' "
			cQrySE2 += " AND SE2.E2_LOJA 	= '"+cLojaFor+"' "

			TCQUERY cQrySE2 NEW ALIAS (cAliasSE2)

			//verifica se o titulo existe
			If !(cAliasSE2)->(EoF())

				cStatus := "Erro"
				cMsg 	:= "Titulo ja incluido na base (Titulo duplicado)."
				cEmpFil := 	Alltrim(cTenantId)

				fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

				Return(.F.)

			EndIf
		
		ENDIF

	//ALTERACAO | EXCLUSAO
	ELSEIF nOpcao = 2

		cQrySE2 := " SELECT  "
		cQrySE2 += " SE2.E2_FILIAL  AS SE2FILIAL, "
		cQrySE2 += " SE2.E2_PREFIXO AS SE2PREFIXO, "
		cQrySE2 += " SE2.E2_NUM     AS SE2NUM, "
		cQrySE2 += " SE2.E2_VALOR   AS SE2VALOR, "
		cQrySE2 += " SE2.E2_SALDO   AS SE2SALDO, "				
		cQrySE2 += " SE2.R_E_C_N_O_ AS SE2RECNO "
		cQrySE2 += " FROM " + RetSqlName("SE2") + " SE2 "
		cQrySE2 += " WHERE 1=1 "
		cQrySE2 += " AND SE2.D_E_L_E_T_ = ' ' "
		cQrySE2 += " AND SE2.E2_XIDAW 	= "+cHeaderID+" "

		TCQUERY cQrySE2 NEW ALIAS (cAliasSE2)

		If !(cAliasSE2)->(EoF())

			IF (cAliasSE2)->SE2SALDO != (cAliasSE2)->SE2VALOR

				cStatus := "Erro"
				cMsg 	:= "Título já possui baixas. Por gentileza, estornar as baixas."
				cEmpFil := 	Alltrim(cTenantId)

				fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

				Return(.F.)

			ENDIF

		ELSE

			cStatus := "Erro"
			cMsg 	:= "Título nao encontrado com ID enviado no Header {ID "+cHeaderID+"}"
			cEmpFil := 	Alltrim(cTenantId)

			fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

			Return(.F.)

		ENDIF

	//ESTORNO
	ELSEIF nOpcao = 3

		cQrySE2 := " SELECT  "
		cQrySE2 += " SE2.E2_FILIAL  AS SE2FILIAL, "
		cQrySE2 += " SE2.E2_PREFIXO AS SE2PREFIXO, "
		cQrySE2 += " SE2.E2_NUM     AS SE2NUM, "
		cQrySE2 += " SE2.E2_VALOR   AS SE2VALOR, "
		cQrySE2 += " SE2.E2_SALDO   AS SE2SALDO, "				
		cQrySE2 += " SE2.R_E_C_N_O_ AS SE2RECNO "
		cQrySE2 += " FROM " + RetSqlName("SE2") + " SE2 "
		cQrySE2 += " WHERE 1=1 "
		cQrySE2 += " AND SE2.D_E_L_E_T_ = ' ' "
		cQrySE2 += " AND SE2.E2_XIDAW 	= "+cHeaderID+" "

		TCQUERY cQrySE2 NEW ALIAS (cAliasSE2)

		If !(cAliasSE2)->(EoF())

			IF (cAliasSE2)->SE2SALDO = (cAliasSE2)->SE2VALOR

				cStatus := "Erro"
				cMsg 	:= "Título não possui baixas. nao pode ser estornado."
				cEmpFil := 	Alltrim(cTenantId)

				fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

				Return(.F.)

			ENDIF

		ELSE

			cStatus := "Erro"
			cMsg 	:= "Título nao encontrado com ID enviado no Header {ID "+cHeaderID+"}"
			cEmpFil := 	Alltrim(cTenantId)

			fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

			Return(.F.)

		ENDIF

	ENDIF


Return .T.

//CONSULTA DE TITULOS PARA O METODO GET
Static Function fGetTitulo(cHeaderID,oJsonBody,cTenantId)
	
	//Local aLegSE2   := Fa040Legenda("SE2")
	//Local cCgcFor
    Local cPrefixo  := GetMV("MV_PREFAW")
    Local cTipoDoc  := GetMV("MV_TPDOCAW")

	cPrefixo := PadR(cPrefixo,3,"")
	cTipoDoc := PadR(cTipoDoc,3,"")

	IF !Empty(cHeaderID)

		DbSelectArea("SE2")
		//DbSetOrder(18)    // BASE LOCAL - 18
		//DbSetOrder(20)  // BASE CAOA - 20
		SE2->(DbOrderNickName("ID230SE2A")) //E2_FILIAL+E2_XIDAW
		DbSeek(xFilial("SE2")+cHeaderID) // FILIAL + ID INTEGRACAO

	ELSE
		
		DbSelectArea("SA2")
		DbSetOrder(3)
		DbSeek(xFilial("SA2")+oJsonBody["CNPJFOR"]) //E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA
		
		DbSelectArea("SE2")
		DbSetOrder(1)
		DbSeek(xFilial("SE2") + cPrefixo + oJsonBody["NUMERO"] + "01" + cTipoDoc + SA2->A2_COD + SA2->A2_LOJA) //E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA
		
		SA2->(DbCloseArea())

	ENDIF


	IF SE2->(!EoF())

		IF (ALLTRIM(SE2->E2_ORIGEM) $ "FINA667|FINA677") .and. SE2->E2_MOEDA > 1 .AND. SE2->E2_TXMOEDA == 0 .AND. SE2->E2_SALDO > 0

			cStatus := "Ok"
			cID := cHeaderID
			cEmpFil := cTenantId
			cMsg := "Adiantamento de viagem sem taxa."

		ELSEIF E2_TIPO $ "INA/TXA" .and. ROUND(E2_SALDO,2) > 0 .And. E2_OK == "TA"

			cStatus := "Ok"
			cID := cHeaderID
			cEmpFil := cTenantId
			cMsg := "Adiantamento de imp. Bx. com Saldo."

		ELSEIF E2_TIPO == "PA " .and. ROUND(E2_SALDO,2) > 0

			cStatus := "Ok"
			cID := cHeaderID
			cEmpFil := cTenantId
			cMsg := "Adiantamento com Saldo."

		ELSEIF ROUND(E2_SALDO,2) + ROUND(E2_SDACRES,2)  = 0

			cStatus := "Ok"
			cID := cHeaderID
			cEmpFil := cTenantId
			cMsg := "Titulo Baixado."

		ELSEIF !Empty(E2_NUMBOR) .and.(ROUND(E2_SALDO,2)+ ROUND(E2_SDACRES,2) # ROUND(E2_VALOR,2)+ ROUND(E2_ACRESC,2))

			cStatus := "Ok"
			cID := cHeaderID
			cEmpFil := cTenantId
			cMsg := "Titulo baixado paricalmente e em Bordero."

		ELSEIF !Empty(E2_NUMBOR)
			
			cStatus := "Ok"
			cID := cHeaderID
			cEmpFil := cTenantId
			cMsg := "Titulo em Bordero."


		ELSEIF ROUND(E2_SALDO,2)+ ROUND(E2_SDACRES,2) # ROUND(E2_VALOR,2)+ ROUND(E2_ACRESC,2)

			cStatus := "Ok"
			cID := cHeaderID
			cEmpFil := cTenantId
			cMsg := "Baixado Parcialmente"

		ELSE
			
			cStatus := "Ok"
			cID := cHeaderID
			cEmpFil := cTenantId
			cMsg := "Titulo em Aberto."

		ENDIF

		DbSelectArea("SA2")
		SA2->(DbSetOrder(1))
		SA2->(DbSeek(xFilial("SA2")+SE2->E2_FORNECE+SE2->E2_LOJA))
		cCgcFor  := SA2->A2_CGC
		SA2->(DbCloseArea())

		oJsonRet["FILIAL"]				:= EncodeUtf8(Alltrim(SE2->E2_FILIAL))
		oJsonRet["NUMERO"]				:= EncodeUtf8(Alltrim(SE2->E2_NUM))
		oJsonRet["CNPJFOR"]				:= EncodeUtf8(Alltrim(cCgcFor))
		oJsonRet["EMISSAO"]				:= EncodeUtf8(DTOC(SE2->E2_EMISSAO))
		oJsonRet["VENCIMENTO"]			:= EncodeUtf8(DTOC(SE2->E2_VENCTO))
		oJsonRet["VENCREAL"]			:= EncodeUtf8(DTOC(SE2->E2_VENCREA))
		oJsonRet["VALOR"]				:= ROUND(SE2->E2_VALOR,2)
		oJsonRet["HISTORICO"]			:= EncodeUtf8(Alltrim(SE2->E2_HIST))
		oJsonRet["CONTACONTABIL"]		:= EncodeUtf8(Alltrim(SE2->E2_CONTAD))
		oJsonRet["CENTROCUSTO"]			:= EncodeUtf8(Alltrim(SE2->E2_CCUSTO))
		oJsonRet["CLASSEVALOR"]			:= EncodeUtf8(Alltrim(SE2->E2_CLVL))
		oJsonRet["ITEMCONTABIL"]		:= EncodeUtf8(Alltrim(SE2->E2_ITEMCTA))
		oJsonRet["TIPOSAP"]				:= EncodeUtf8(Alltrim(SE2->E2_XTPSAP))
		oJsonRet["ATRIBUICAO"]			:= EncodeUtf8(Alltrim(SE2->E2_XATRIBU))
		oJsonRet["SISTEMAORIGEM"]		:= EncodeUtf8(Alltrim(SE2->E2_XSISLEG))
		oJsonRet["DTHRLEGADO"]			:= EncodeUtf8(Alltrim(SE2->E2_XDTORIG))
		oJsonRet["USERLEGADO"]			:= EncodeUtf8(Alltrim(SE2->E2_XUSRORI))
		oJsonRet["CHASSI"]				:= EncodeUtf8(Alltrim(SE2->E2_XCHASSI))
		oJsonRet["PLACA"]				:= EncodeUtf8(Alltrim(SE2->E2_XPLACA))
		oJsonRet["ID"]					:= EncodeUtf8(cHeaderID)
		oJsonRet["TIPOLANCAMENTO"]		:= EncodeUtf8("PAGAMENTO")
		oJsonRet["STATUS"]				:= EncodeUtf8(cMsg)
		oJsonRet["DATA_COMPENSACAO"]	:= EncodeUtf8(DTOC(SE2->E2_BAIXA))

	ELSE

		cStatus := "Erro"
		cID := cHeaderID
		cEmpFil := cTenantId
		cMsg := "Título nao encontrado com informações enviadas. "
		
		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

	ENDIF
	
	SE2->(DbCloseArea())

Return .T.

//Retorna o proximo ID disponivel de integração
Static Function fProxID()

    Local nProxID
	Local cQuery
	Local cAlias := GetNextAlias()
	
	cQuery := " SELECT  "
	cQuery += " MAX(ZAW.R_E_C_N_O_) AS ZAWRECNO "
	cQuery += " FROM " + RetSqlName("ZAW") + " ZAW "
	cQuery += " WHERE 1=1 "

	TCQUERY cQuery NEW ALIAS (cAlias)

	If !(cAlias)->(EoF())
		nProxID := (cAlias)->ZAWRECNO + 1
	ELSE
		nProxID := 1
	ENDIF
	
	(cAlias)->(DbCloseArea())

Return nProxID



