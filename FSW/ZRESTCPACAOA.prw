#INCLUDE "TOTVS.CH"
#INCLUDE "PROTHEUS.CH"
#INCLUDE "RESTFUL.CH"
#INCLUDE "PARMTYPE.CH"
#INCLUDE "TOPCONN.CH"
#Include "TBICONN.CH"

#DEFINE ENTER	CHR(13) + CHR(10)

/*

WebService para integracao CAOA - Protheus (Contas a Pagar)
@type function
@version 1.0 
@author Eduardo Amaral
@since 16/07/2025

*/


USER FUNCTION ZRESTCPACAOA()
RETURN

WSRESTFUL CAOACPA  DESCRIPTION "Serviço REST para Manutenção Contas a Pagar - Protheus CAOA" FORMAT 'application/json'

	WSMETHOD POST	ID1	DESCRIPTION "Inclusao de Titulos do Contas a Pagar" 			WSSYNTAX "v1/cpa" PATH "v1/cpa" PRODUCES APPLICATION_JSON

	WSMETHOD PUT	ID2	DESCRIPTION "Alteração/Estorno de Titulos do Contas a Pagar" 	WSSYNTAX "v1/cpa" PATH "v1/cpa" PRODUCES APPLICATION_JSON

	WSMETHOD DELETE	ID3	DESCRIPTION "Exclusao de Titulos do Contas a Pagar" 			WSSYNTAX "v1/cpa" PATH "v1/cpa" PRODUCES APPLICATION_JSON

	WSMETHOD GET	ID4	DESCRIPTION "Consulta de Status Titulos do Contas a Pagar" 		WSSYNTAX "v1/cpa" PATH "v1/cpa" PRODUCES APPLICATION_JSON

END WSRESTFUL


//METODO POST 
WSMETHOD POST ID1 WSRECEIVE WSSERVICE CAOACPA

	Local cJson    	:= ::GetContent()
	Local oJson    	:= NIL
	Local oJsonBody := JsonObject():New()	
	Local cTenantId := ::GetHeader('tenantid')
	Local cOrigin  	:= ::GetHeader('origem')
	Local nIDInt 	:= fProxID()
	Local aIncTit	:= {}
	Local bErrBlq   := NIL

	//variaveis de controle de retorno
	Private cStatus	:= ""
	Private cTipo	:= "INCLUIR_TITULO_PAG"
	Private cMsg	:= ""
	Private cID		:= ""
	Private cEmpFil	:= ""

	//json de retorno
	Private cJsonRet := ""
	Private oJsonRet := JsonObject():New()	

    // Variavel estática de erro
    cErroRot    := ""   

    // Controle de erros de execução
    bErrBlq     := ErrorBlock( {|e| CtlErrEx(e)} )  

    //Controla transação
    BEGIN SEQUENCE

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
		If (Alltrim(cOrigin) != "AUTOWARE")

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
		aIncTit := fExecTit(oJsonBody,nIDInt,0,3)	//BODY | ID INTEGRA | ID HEADER INTEGRA | OPCAO EXECAUTO

		IF aIncTit[1,1] = Nil
			aIncTit := {}
			aAdd(aIncTit,{.F.,"Erro na rotina automatica do titulo. {FINA050}"})
		ENDIF

		//VERIFICA SE O TITULO FOI INSERIDO CORRETAMENTE.
		If aIncTit[1,1] = .T.
			
			cStatus := "OK"
			cMsg 	:= aIncTit[1,2]
			cID 	:= Alltrim(Str(nIDInt,12))
			cEmpFil := cTenantId

			cMsg := FwNoAccent(cMsg)
			//cMsg := Strtran( StrTran( Strtran( StrTran( cMsg    ,CHR(13)    ,"")    ,CHR(10)    ,"")    ,"'"    ,"")    ,'"'    ,"")
			//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg   ,"/"    ,"")    ,"["    ,"")    ,"]"    ,"")    ,"{"    ,"")    ,"}"    ,"" )
			//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg , ":" ,"")    ,"%"    ,"") , "$",""),"-","" ) ,"<"    ,"")

			fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
			
			U_ZMUROAW(cTenantId,cTipo,"I",nIDInt,cJson,cJsonRet,"SE2")

			//::SetStatus(200)
			//::SetContentType(APPLICATION_JSON)
			//::SetResponse( FWJSonSerialize(oJsonRet) )
			//FreeObj(oJsonRet)

		Else

			cStatus := "Erro"
			cMsg 	:= aIncTit[1,2]
			cEmpFil := cTenantId

			cMsg := FwNoAccent(cMsg)
			//cMsg := Strtran( StrTran( Strtran( StrTran( cMsg    ,CHR(13)    ,"")    ,CHR(10)    ,"")    ,"'"    ,"")    ,'"'    ,"")
			//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg   ,"/"    ,"")    ,"["    ,"")    ,"]"    ,"")    ,"{"    ,"")    ,"}"    ,"" )
			//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg , ":" ,"")    ,"%"    ,"") , "$",""),"-","" ) ,"<"    ,"")

			fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

			U_ZMUROAW(cTenantId,cTipo,"E",nIDInt,cJson,cJsonRet,"SE2")

			::SetStatus(400)
			::SetContentType(APPLICATION_JSON)
			::SetResponse( FWJSonSerialize(oJsonRet) )
			FreeObj(oJsonRet)
			Return(.F.)

		ENDIF

	END SEQUENCE

	//Analisa se existe algum tipo de erro
	ErrorBlock(bErrBlq)

	If !Empty(cErroRot) // errorlog
		
		cStatus := "Erro"
		cMsg := cErroRot	
		cEmpFil := cTenantId
		
		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return(.F.)

	Else

		::SetStatus(200)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)

	Endif

Return .T.

//METODO PUT 
WSMETHOD PUT ID2 WSRECEIVE WSSERVICE CAOACPA

	Local cJson    	:= ::GetContent()
	Local oJson    	:= NIL
	Local oJsonBody := JsonObject():New()	
	Local cTenantId := ::GetHeader('tenantid')
	Local cOrigin  	:= ::GetHeader('origem')
	Local cHeaderID	:= ::GetHeader('idint')
	Local aIncTit	:= {}
	Local bErrBlq   := NIL

	//variaveis de controle de retorno
	Private cStatus	:= ""
	Private cTipo	:= "ALTERAR_TITULO_PAG"
	Private cMsg	:= ""
	Private cID		:= ""
	Private cEmpFil	:= ""

	//json de retorno
	Private cJsonRet := ""
	Private oJsonRet := JsonObject():New()	

    // Variavel estática de erro
    cErroRot    := ""   

    // Controle de erros de execução
    bErrBlq     := ErrorBlock( {|e| CtlErrEx(e)} )  

    //Controla transação
    BEGIN SEQUENCE
		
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
		If (Alltrim(cOrigin) != "AUTOWARE")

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
		IF fTitDupl(oJsonBody,cTenantId,cHeaderID,2) = .F.

			::SetStatus(400)
			::SetContentType(APPLICATION_JSON)
			::SetResponse( FWJSonSerialize(oJsonRet) )
			FreeObj(oJsonRet)
			Return( .F. )

		ENDIF


		aIncTit := fExecTit(oJsonBody,Val(cHeaderID),cHeaderID,4)	//BODY | ID INTEGRA | ID HEADER INTEGRA | OPCAO EXECAUTO

		IF aIncTit[1,1] = Nil
			aIncTit := {}
			aAdd(aIncTit,{.F.,"Erro na rotina automatica do titulo. {FINA050}"})
		ENDIF

		//VERIFICA SE O TITULO FOI INSERIDO CORRETAMENTE.
		If aIncTit[1,1] = .T.
			
			cStatus := "OK"
			cMsg 	:= aIncTit[1,2]
			cID 	:= cHeaderID
			cEmpFil := cTenantId

			cMsg := FwNoAccent(cMsg)
			//cMsg := Strtran( StrTran( Strtran( StrTran( cMsg    ,CHR(13)    ,"")    ,CHR(10)    ,"")    ,"'"    ,"")    ,'"'    ,"")
			//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg   ,"/"    ,"")    ,"["    ,"")    ,"]"    ,"")    ,"{"    ,"")    ,"}"    ,"" )
			//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg , ":" ,"")    ,"%"    ,"") , "$",""),"-","" ) ,"<"    ,"")

			fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

			U_ZMUROAW(cTenantId,cTipo,"I",Val(cHeaderID),cJson,cJsonRet,"SE2")

		Else

			cStatus := "Erro"
			cMsg 	:= aIncTit[1,2]
			cEmpFil := cTenantId

			cMsg := FwNoAccent(cMsg)
			//cMsg := Strtran( StrTran( Strtran( StrTran( cMsg    ,CHR(13)    ,"")    ,CHR(10)    ,"")    ,"'"    ,"")    ,'"'    ,"")
			//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg   ,"/"    ,"")    ,"["    ,"")    ,"]"    ,"")    ,"{"    ,"")    ,"}"    ,"" )
			//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg , ":" ,"")    ,"%"    ,"") , "$",""),"-","" ) ,"<"    ,"")

			fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
			
			U_ZMUROAW(cTenantId,cTipo,"E",Val(cHeaderID),cJson,cJsonRet,"SE2")
			
			::SetStatus(400)
			::SetContentType(APPLICATION_JSON)
			::SetResponse( FWJSonSerialize(oJsonRet) )
			FreeObj(oJsonRet)
			Return(.F.)

		ENDIF

	END SEQUENCE

	//Analisa se existe algum tipo de erro
    ErrorBlock(bErrBlq)

	If !Empty(cErroRot) // errorlog
		
		cStatus := "Erro"
		cMsg := cErroRot	
		cEmpFil := cTenantId
		
		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return(.F.)

	Else

		::SetStatus(200)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)

	Endif

Return .T.

//METODO DELETE 
WSMETHOD DELETE ID3 WSRECEIVE WSSERVICE CAOACPA
	
	Local cJson    	:= ::GetContent()
	Local oJsonBody := JsonObject():New()	
	Local cTenantId := ::GetHeader('tenantid')
	Local cOrigin  	:= ::GetHeader('origem')
	Local cHeaderID	:= ::GetHeader('idint')
	Local aIncTit	:= {}
	Local aTit		:= {}
	Local bErrBlq   := NIL

	//variaveis de controle de retorno
	Private cStatus	:= ""
	Private cTipo	:= "EXCLUIR_TITULO_PAG"
	Private cMsg	:= ""
	Private cID		:= ""
	Private cEmpFil	:= ""

	//json de retorno
	Private cJsonRet := ""
	Private oJsonRet := JsonObject():New()	

    // Variavel estática de erro
    cErroRot    := ""   

    // Controle de erros de execução
    bErrBlq     := ErrorBlock( {|e| CtlErrEx(e)} )  

    //Controla transação
    BEGIN SEQUENCE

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
		If (Alltrim(cOrigin) != "AUTOWARE")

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
		IF fTitDupl(IF(Empty(cJson),aTit,oJsonBody),cTenantId,cHeaderID,2) = .F.

			::SetStatus(400)
			::SetContentType(APPLICATION_JSON)
			::SetResponse( FWJSonSerialize(oJsonRet) )
			FreeObj(oJsonRet)
			Return( .F. )

		ENDIF


		/* A PARTIR DAQUI TUDO OK SEGUIR COM ALTERACAO DO TITULO E TABELA MURO */

		// 3 - Inclusao, 4 - Alteração, 5 - Exclusão
		aIncTit := fExecTit(IF(Empty(cJson),aTit,oJsonBody),Val(cHeaderID),cHeaderID,5)	//BODY | ID INTEGRA | ID HEADER INTEGRA | OPCAO EXECAUTO

		IF aIncTit[1,1] = Nil
			aIncTit := {}
			aAdd(aIncTit,{.F.,"Erro na rotina automatica do titulo. {FINA050}"})
		ENDIF

		//VERIFICA SE O TITULO FOI INSERIDO CORRETAMENTE.
		If aIncTit[1,1] = .T.
			
			cStatus := "OK"
			cMsg 	:= aIncTit[1,2]
			cID 	:= cHeaderID
			cEmpFil := cTenantId

			cMsg := FwNoAccent(cMsg)
			//cMsg := Strtran( Strtran( Strtran( Strtran( cMsg    ,CHR(13)    ,"")    ,CHR(10)    ,"")    ,"'"    ,"")    ,'"'    ,"")
			//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg   ,"/"    ,"")    ,"["    ,"")    ,"]"    ,"")    ,"{"    ,"")    ,"}"    ,"" )
			//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg , ":" ,"")    ,"%"    ,"") , "$",""),"-","" ) ,"<"    ,"")

			fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
			
			U_ZMUROAW(cTenantId,cTipo,"I",Val(cHeaderID),cJson,cJsonRet,"SE2")

		Else

			cStatus := "Erro"
			cMsg 	:= aIncTit[1,2]
			cEmpFil := cTenantId

			cMsg := FwNoAccent(cMsg)
			//cMsg := Strtran( Strtran( Strtran( Strtran( cMsg    ,CHR(13)    ,"")    ,CHR(10)    ,"")    ,"'"    ,"")    ,'"'    ,"")
			//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg   ,"/"    ,"")    ,"["    ,"")    ,"]"    ,"")    ,"{"    ,"")    ,"}"    ,"" )
			//cMsg := Strtran( Strtran( Strtran( Strtran( Strtran( cMsg , ":" ,"")    ,"%"    ,"") , "$",""),"-","" ) ,"<"    ,"")

			fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)
			
			U_ZMUROAW(cTenantId,cTipo,"E",Val(cHeaderID),cJson,cJsonRet,"SE2")
			
			::SetStatus(400)
			::SetContentType(APPLICATION_JSON)
			::SetResponse( FWJSonSerialize(oJsonRet) )
			FreeObj(oJsonRet)
			Return(.F.)

		ENDIF

	END SEQUENCE

	//Analisa se existe algum tipo de erro
    ErrorBlock(bErrBlq)

	If !Empty(cErroRot) // errorlog
		
		cStatus := "Erro"
		cMsg := cErroRot	
		cEmpFil := cTenantId
		
		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return(.F.)
	Else
	
		::SetStatus(200)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)

	Endif

Return .T.

//METODO GET 
WSMETHOD GET ID4 WSRECEIVE WSSERVICE CAOACPA
	
	Local cJson    	:= ::GetContent()
	Local oJson    	:= NIL
	Local oJsonBody := JsonObject():New()	

	Local cTenantId := ::GetHeader('tenantid')
	Local cOrigin  	:= ::GetHeader('origem')
	Local cHeaderID	:= ::GetHeader('idint')
	Local bErrBlq   := NIL

	//variaveis de controle de retorno
	Private cStatus	:= ""
	Private cTipo	:= "CONSULTAR_TITULO_PAG"
	Private cMsg	:= ""
	Private cID		:= ""
	Private cEmpFil	:= ""

	//json de retorno
	Private oJsonRet := JsonObject():New()	

    // Variavel estática de erro
    cErroRot    := ""   

    // Controle de erros de execução
    bErrBlq     := ErrorBlock( {|e| CtlErrEx(e)} )  

    //Controla transação
    BEGIN SEQUENCE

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
		If (Alltrim(cOrigin) != "AUTOWARE")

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

	END SEQUENCE

	//Analisa se existe algum tipo de erro
    ErrorBlock(bErrBlq)

	If !Empty(cErroRot) // errorlog
		
		cStatus := "Erro"
		cMsg := cErroRot	
		cEmpFil := cTenantId
		
		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		::SetStatus(400)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)
		Return(.F.)

	Else

		::SetStatus(200)
		::SetContentType(APPLICATION_JSON)
		::SetResponse( FWJSonSerialize(oJsonRet) )
		FreeObj(oJsonRet)

	Endif

Return .T.


/* ------------------------------------- FUNCOES STATICAS ------------------------------------- */

//Funcao responsavel por montar o json de retorno
Static Function fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

	oJsonRet["Status"] 	 		:= EncodeUtf8(cStatus)
	oJsonRet["Tipo"] 	 		:= EncodeUtf8(cTipo)
	oJsonRet["Mensagem"] 		:= EncodeUtf8(cMsg)
	oJsonRet["ID"] 		 		:= EncodeUtf8(cID)
	oJsonRet["Empresa/Filial"] 	:= EncodeUtf8(cEmpFil)

	cJsonRet :='{' + CRLF
	cJsonRet +='	"Status": "'+cStatus+ '",' + CRLF
	cJsonRet +='	"Tipo": "'+cTipo+'",' + CRLF
	cJsonRet +='	"Mensagem": "'+cMsg+'",' + CRLF
	cJsonRet +='	"ID": "'+cID+'",' + CRLF
	cJsonRet +='	"Empresa/Filial": "'+cEmpFil+'"' + CRLF
	cJsonRet +='}' + CRLF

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

	//REGRA REMOVIDA APOS IMPLEMENTAÇÃO DE VENCIMENTO AUTOMATICO ATRAVES DO PARAMETRO {MV_VENCAW}.
	/*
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
	*/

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

	IF Empty(Alltrim(oJsonBody["DADOS"]["TIPOCAOA"])) .OR. ( oJsonBody["DADOS"]["TIPOCAOA"] == Nil )
		
		cStatus := "Erro"
		cMsg 	:= "Estrutura invalida. (TIPOCAOA)"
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

	IF /* Empty(Alltrim(oJsonBody["DADOS"]["CHASSI"])) .OR. */ ( oJsonBody["DADOS"]["CHASSI"] == Nil )

		cStatus := "Erro"
		cMsg 	:= "Estrutura invalida. (CHASSI)"
		cEmpFil := 	Alltrim(cTenantId)

		fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

		Return(.F.)

	ENDIF
	

	IF /*Empty(Alltrim(oJsonBody["DADOS"]["PLACA"])) .OR. */ ( oJsonBody["DADOS"]["PLACA"] == Nil )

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

	/* ------------- VALIDACAO TIPOCAOA (ZE8) ------------- */
	DbSelectArea("ZE8")
	ZE8->(DbSetOrder(1))
	ZE8->(DbSeek(xFilial("ZE8")+oJsonBody["DADOS"]["TIPOCAOA"]))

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
	cQryZE8 += " AND ZE8.ZE8_CODIGO = '"+oJsonBody["DADOS"]["TIPOCAOA"]+"' "

	TCQUERY cQryZE8 NEW ALIAS (cAliasZE8)

	//verifica se o TIPOCAOA existe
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
	Local cQryEA	:= ""
	Local cAliasEA  := GetNextAlias()
	Local cCodFor	:= ""
	Local cLojaFor	:= ""
	Local cPrefixo  := GetMV("MV_PREFAW")
	Local cTipoDoc  := ""

	//INCLUSAO
	IF nOpcao = 1

		cTipoDoc := IF(oJsonBody["DADOS"]["STATUSINTEGRACAO"]="EA","NDF",GetMV("MV_TPDOCAW"))     // SE FOR ESTORNO = NDF | SE NAO = PARAMETRO MV_TPDOCAW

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
			cQrySE2 += " AND SE2.E2_FILIAL 	= '"+SubStr(oJsonBody["DADOS"]["FILIAL"],1,4)+"' "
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
				
				(cAliasSE2)->(DbCloseArea())
				
				Return(.F.)

			EndIf
		
			//VALIDACAO DE INCLUSAO DO TITULO DE ESTORNO (SO PERMITE INCLUIR SE EXISTIR TITULO ORIGINAL).
			IF oJsonBody["DADOS"]["TIPOCAOA"] = "EA"

				cQryEA := " SELECT  "		
				cQryEA += " SE2.R_E_C_N_O_ AS SE2RECNO "
				cQryEA += " FROM " + RetSqlName("SE2") + " SE2 "
				cQryEA += " WHERE 1=1 "
				cQryEA += " AND SE2.D_E_L_E_T_  = ' ' "
				cQryEA += " AND SE2.E2_FILIAL 	= '"+SubStr(oJsonBody["DADOS"]["FILIAL"],1,4)+"' "
				cQryEA += " AND SE2.E2_PREFIXO  = '"+cPrefixo+"' "
				cQryEA += " AND SE2.E2_NUM 	    = '"+oJsonBody["DADOS"]["NUMERO"]+"' "
				cQryEA += " AND SE2.E2_PARCELA  = '01' "
				cQryEA += " AND SE2.E2_TIPO 	<> 'NDF' " //= '"+GetMV("MV_TPDOCAW")+"' "
				cQryEA += " AND SE2.E2_FORNECE  = '"+cCodFor+"' "
				cQryEA += " AND SE2.E2_LOJA 	= '"+cLojaFor+"' "

				TCQUERY cQryEA NEW ALIAS (cAliasEA)

				//verifica se o titulo existe
				If (cAliasEA)->(EoF())

					cStatus := "Erro"
					cMsg 	:= "Titulo Original nao Encontrado. (Não é possivel incluir titulo de Estorno sem titulo original.)"
					cEmpFil := 	Alltrim(cTenantId)

					fMontaRet(cStatus,cTipo,cMsg,cID,cEmpFil)

					(cAliasEA)->(DbCloseArea())

					Return(.F.)

				EndIf

			ENDIF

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
		//DbSetOrder(20)  	// BASE CAOA - 20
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
			nIDStat := 8
			cMsg := "Adiantamento de viagem sem taxa."

		ELSEIF E2_TIPO $ "INA/TXA" .and. ROUND(E2_SALDO,2) > 0 .And. E2_OK == "TA"

			cStatus := "Ok"
			cID := cHeaderID
			cEmpFil := cTenantId
			nIDStat := 7
			cMsg := "Adiantamento de imp. Bx. com Saldo."

		ELSEIF E2_TIPO == "PA " .and. ROUND(E2_SALDO,2) > 0

			cStatus := "Ok"
			cID := cHeaderID
			cEmpFil := cTenantId
			nIDStat := 6
			cMsg := "Adiantamento com Saldo."

		ELSEIF ROUND(E2_SALDO,2) + ROUND(E2_SDACRES,2)  = 0

			cStatus := "Ok"
			cID := cHeaderID
			cEmpFil := cTenantId
			nIDStat := 2
			cMsg := "Titulo Baixado."

		ELSEIF !Empty(E2_NUMBOR) .and.(ROUND(E2_SALDO,2)+ ROUND(E2_SDACRES,2) # ROUND(E2_VALOR,2)+ ROUND(E2_ACRESC,2))

			cStatus := "Ok"
			cID := cHeaderID
			cEmpFil := cTenantId
			nIDStat := 5
			cMsg := "Titulo baixado paricalmente e em Bordero."

		ELSEIF !Empty(E2_NUMBOR)
			
			cStatus := "Ok"
			cID := cHeaderID
			cEmpFil := cTenantId
			nIDStat := 3
			cMsg := "Titulo em Bordero."

		ELSEIF ROUND(E2_SALDO,2)+ ROUND(E2_SDACRES,2) # ROUND(E2_VALOR,2)+ ROUND(E2_ACRESC,2)

			cStatus := "Ok"
			cID := cHeaderID
			cEmpFil := cTenantId
			nIDStat := 4
			cMsg := "Baixado Parcialmente"

		ELSE
			
			cStatus := "Ok"
			cID := cHeaderID
			cEmpFil := cTenantId
			nIDStat := 1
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
		oJsonRet["TIPOCAOA"]			:= EncodeUtf8(Alltrim(SE2->E2_XTPSAP))
		oJsonRet["ATRIBUICAO"]			:= EncodeUtf8(Alltrim(SE2->E2_XATRIBU))
		oJsonRet["SISTEMAORIGEM"]		:= EncodeUtf8(Alltrim(SE2->E2_XSISLEG))
		oJsonRet["DTHRLEGADO"]			:= EncodeUtf8(Alltrim(SE2->E2_XDTORIG))
		oJsonRet["USERLEGADO"]			:= EncodeUtf8(Alltrim(SE2->E2_XUSRORI))
		oJsonRet["CHASSI"]				:= EncodeUtf8(Alltrim(SE2->E2_XCHASSI))
		oJsonRet["PLACA"]				:= EncodeUtf8(Alltrim(SE2->E2_XPLACA))
		oJsonRet["ID"]					:= EncodeUtf8(cHeaderID)
		oJsonRet["TIPOLANCAMENTO"]		:= EncodeUtf8("PAGAMENTO")
		oJsonRet["IDSTATUS"]			:= nIDStat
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

//Execauto SE2 - Contas a Pagar
Static Function fExecTit(oJsonBody,nIDInt,cHeaderID,nOpcao)

    Local cQrySE2
    Local cAliasSE2 := GetNextAlias()
    Local cQrySED
    Local cAliasSED := GetNextAlias()
    //Local nI
    Local cCodFor  := ""
    Local cLojaFor := ""
    Local cNomeFor := ""
    
    Local cPrefixo  := GetMV("MV_PREFAW")
    Local cTipoDoc  := ""
    Local cNatAW    := ""
    Local cWFApv    := GetMV("MV_WFAW")
	Local cVencAW	:= GetMV("MV_VENCAW")	// 07/11/2025 - DIA DO VENCIMENTO FIXO DOS TITULOS

    //Local cLog     := ""
    Local aTitulo  := {}
    Local aRet     := {}

	//variaveis de controle log execauto
	//Private lMSHelpAuto     := .T.
    //Private lAutoErrNoFile  := .T.
    //Private lMsErroAuto     := .F.

	Local cMessage          as Character
	Local cFileError        as Character
	Private lMsHelpAuto     as Logical
	Private lMsErroAuto     as Logical       

    lMsHelpAuto	:= .T.
    lMsErroAuto	:= .F.

    //INCLUSAO - OPCAO - 3
    IF nOpcao = 3

		IF Alltrim(cVencAW) = ""
			cMessage := "Dia de vencimento nao preechido - Parametro {MV_VENCAW}."
			aAdd(aRet, {.F.,cMessage})
		ENDIF

        cTipoDoc := IF(oJsonBody["DADOS"]["STATUSINTEGRACAO"]="EA","NDF",GetMV("MV_TPDOCAW"))     // SE FOR ESTORNO = NDF | SE NAO = PARAMETRO MV_TPDOCAW
    
        DbSelectArea("SA2")
        SA2->(DbSetOrder(3))
        // INDICE - A2_FILIAL+A2_CGC
        SA2->(DbSeek(xFilial("SA2")+oJsonBody["DADOS"]["CNPJFOR"]))

        cCodFor  := SA2->A2_COD
        cLojaFor := SA2->A2_LOJA
        cNomeFor := SA2->A2_NREDUZ

        SA2->(DbCloseArea())

        cQrySED := " SELECT  "		
        cQrySED += " SED.ED_CODIGO AS NATUREZA, "
        cQrySED += " SED.R_E_C_N_O_ AS ZE8RECNO "
        cQrySED += " FROM " + RetSqlName("SED") + " SED "
        cQrySED += " WHERE 1=1 "
        cQrySED += " AND SED.D_E_L_E_T_ = ' ' "
        cQrySED += " AND SED.ED_TIPO = '2' "
        cQrySED += " AND SED.ED_USO = '2' "
        cQrySED += " AND SED.ED_MSBLQL = '2' "
        cQrySED += " AND SED.ED_XTIPO = '"+oJsonBody["DADOS"]["TIPOCAOA"]+"' "

        TCQUERY cQrySED NEW ALIAS (cAliasSED)

        If !(cAliasSED)->(EoF())
            cNatAW := (cAliasSED)->NATUREZA
        ELSE
            cNatAW := GetMV("MV_NATAW")
        ENDIF
        	
        (cAliasSED)->(DbCloseArea())

        aTitulo := {}
        aAdd(aTitulo, {"E2_FILIAL"  , SubStr(oJsonBody["DADOS"]["FILIAL"],1,4)						,Nil})
        aAdd(aTitulo, {"E2_NUM"     , oJsonBody["DADOS"]["NUMERO"]			    					,Nil})
        aAdd(aTitulo, {"E2_PREFIXO" , cPrefixo								    					,Nil})
        aAdd(aTitulo, {"E2_PARCELA" , "01"		                                					,Nil})
        aAdd(aTitulo, {"E2_TIPO"    , cTipoDoc														,Nil})
        aAdd(aTitulo, {"E2_NATUREZ" , cNatAW	                                					,Nil})
        aAdd(aTitulo, {"E2_FORNECE" , cCodFor								    					,Nil})
        aAdd(aTitulo, {"E2_LOJA"    , cLojaFor							    						,Nil})
        aAdd(aTitulo, {"E2_NOMFOR"  , cNomeFor								    					,Nil})
        aAdd(aTitulo, {"E2_EMISSAO" , CtoD(oJsonBody["DADOS"]["EMISSAO"])	    					,Nil})
        aAdd(aTitulo, {"E2_VENCTO"  , STOD(Substr(DTOS(MonthSum(CtoD(oJsonBody["DADOS"]["EMISSAO"]),1)),1,6) + Alltrim(cVencAW))	,Nil}) //REGRA ADICIONADA DIA 15 DO MES SUBSEQUENTE.
        aAdd(aTitulo, {"E2_VALOR"   , oJsonBody["DADOS"]["VALOR"]			    					,Nil})
		aAdd(aTitulo, {"E2_CONTAD"  , oJsonBody["DADOS"]["CONTACONTABIL"]	    					,Nil})
		aAdd(aTitulo, {"E2_HIST"    , oJsonBody["DADOS"]["HISTORICO"]		    					,Nil})
        aAdd(aTitulo, {"E2_CCUSTO"	, oJsonBody["DADOS"]["CENTROCUSTO"]		    					,NIL})
        aAdd(aTitulo, {"E2_CLVL"	, oJsonBody["DADOS"]["CLASSEVALOR"]		    					,NIL})
        aAdd(aTitulo, {"E2_ITEMCTA",  oJsonBody["DADOS"]["ITEMCONTABIL"]	    					,NIL})
        aAdd(aTitulo, {"E2_MOEDA"   , 1										    					,Nil})
        aAdd(aTitulo, {"E2_XIDAW"   , nIDInt								    					,NIL})
        /* ------------------- CAMPOS ESPECIFICOS CAOA ------------------- */
		aAdd(aTitulo, { "E2_XTPSAP" , oJsonBody["DADOS"]["TIPOCAOA"]			    				,NIL})
        aAdd(aTitulo, { "E2_XWFAPV" , cWFApv                    			    					,NIL})
        aAdd(aTitulo, { "E2_XATRIBU", oJsonBody["DADOS"]["ATRIBUICAO"]		    					,NIL})
        aAdd(aTitulo, { "E2_XSISLEG", oJsonBody["DADOS"]["SISTEMAORIGEM"]	    					,NIL})
        aAdd(aTitulo, { "E2_XDTORIG", CtoD(oJsonBody["DADOS"]["DTHRLEGADO"])    					,NIL})
        aAdd(aTitulo, { "E2_XUSRORI", oJsonBody["DADOS"]["USERLEGADO"]		    					,NIL})
        aAdd(aTitulo, { "E2_XCHASSI", oJsonBody["DADOS"]["CHASSI"]			    					,NIL})
        aAdd(aTitulo, { "E2_XPLACA" , oJsonBody["DADOS"]["PLACA"]			    					,NIL})
		/* ------------------ MELHORIA SOLICITADA - 01/10/2025 ------------------ */
		aAdd(aTitulo, { "E2_XBLOCKP" , "A"									    					,NIL})
		aAdd(aTitulo, { "E2_ORIGEM" , "AUTOWARE"			    									,NIL})
        
		aTitulo := FwVetByDic(aTitulo, 'SE2')
		
		Begin Transaction

			MSExecAuto({|x,y| FINA050(x,y)}, aTitulo, 3)

			//Se houve erro, mostra o erro ao usuÃ¡rio e desarma a transaÃ§Ã£o
			If lMsErroAuto

				// Cria um diretório para gravar o arquivo de erro
				FwMakeDir('\xrest_errors\')

				cFileError := 'error_' + dToS(Date()) + '_' + StrTran(Time(), ':', '') + '.log'

				// Grava o arquivo de erro e obtém seu conteúdo
				cMessage := MostraErro('/xrest_errors', cFileError)

				// Apaga o arquivo de erro
				fErase('\xrest_errors\' + cFileError)

				aAdd(aRet, {.F.,cMessage})
		
			Else
				
				cMessage := "Titulo Inserido com sucesso ID {"+Alltrim(Str(nIDInt,12))+"}."
				
				aAdd(aRet, {.T.,cMessage})

			EndIf

		End Transaction

    //ALTERACAO - OPCAO - 4
    ELSEIF nOpcao = 4

		IF Alltrim(cVencAW) = ""
			cMessage := "Dia de vencimento nao preechido - Parametro {MV_VENCAW}."
			aAdd(aRet, {.F.,cMessage})
		ENDIF

        DbSelectArea("SA2")
        SA2->(DbSetOrder(3))
        // INDICE - A2_FILIAL+A2_CGC
        SA2->(DbSeek(xFilial("SA2")+oJsonBody["DADOS"]["CNPJFOR"]))

        cCodFor  := SA2->A2_COD
        cLojaFor := SA2->A2_LOJA
        cNomeFor := SA2->A2_NREDUZ

        SA2->(DbCloseArea())

        cQrySE2 := " SELECT  "
        cQrySE2 += " SE2.E2_FILIAL  AS SE2FILIAL, "
        cQrySE2 += " SE2.E2_PREFIXO AS SE2PREFIXO, "
        cQrySE2 += " SE2.E2_NUM     AS SE2NUM, "
        cQrySE2 += " SE2.E2_PARCELA AS SE2PARCELA, "
        cQrySE2 += " SE2.E2_TIPO    AS SE2TIPO, "				
        cQrySE2 += " SE2.E2_NATUREZ AS SE2NATUREZA, "	
        cQrySE2 += " SE2.E2_XWFAPV  AS SE2WFAPV, "
        cQrySE2 += " SE2.E2_XTPSAP  AS SE2TIPOCAOA, "        
        cQrySE2 += " SE2.E2_FORNECE AS SE2FORNECE, "
        cQrySE2 += " SE2.E2_LOJA    AS SE2LOJA "
        cQrySE2 += " FROM " + RetSqlName("SE2") + " SE2 "
        cQrySE2 += " WHERE 1=1 "
        cQrySE2 += " AND SE2.D_E_L_E_T_ = ' ' "
        cQrySE2 += " AND SE2.E2_XIDAW 	= "+cHeaderID+" "

        TCQUERY cQrySE2 NEW ALIAS (cAliasSE2)

        //verifica se o titulo existe
        If !(cAliasSE2)->(EoF())
        
            aTitulo := {}
            aAdd(aTitulo, {"E2_FILIAL"  , (cAliasSE2)->SE2FILIAL      									,Nil})
            aAdd(aTitulo, {"E2_PREFIXO" , (cAliasSE2)->SE2PREFIXO	    								,Nil})
            aAdd(aTitulo, {"E2_NUM"     , (cAliasSE2)->SE2NUM         									,Nil})
            aAdd(aTitulo, {"E2_PARCELA" , (cAliasSE2)->SE2PARCELA    									,Nil})
            aAdd(aTitulo, {"E2_TIPO"    , (cAliasSE2)->SE2TIPO											,Nil})
            aAdd(aTitulo, {"E2_NATUREZ" , (cAliasSE2)->SE2NATUREZA              						,Nil})
            aAdd(aTitulo, {"E2_FORNECE" , cCodFor														,Nil})
            aAdd(aTitulo, {"E2_LOJA"    , cLojaFor														,Nil})
            aAdd(aTitulo, {"E2_NOMFOR"  , cNomeFor														,NIL})
            aAdd(aTitulo, {"E2_CLVL"	, oJsonBody["DADOS"]["CLASSEVALOR"]								,Nil})
            aAdd(aTitulo, {"E2_EMISSAO" , CtoD(oJsonBody["DADOS"]["EMISSAO"])							,Nil})
            aAdd(aTitulo, {"E2_VENCTO"  , STOD(Substr(DTOS(MonthSum(DATE(),1)),1,6) + Alltrim(cVencAW))	,Nil}) //REGRA ADICIONADA DIA 15 DO MES SUBSEQUENTE.
            //aAdd(aTitulo, {"E2_VENCREA" , STOD(Substr(DTOS(MonthSum(DATE(),1)),1,6) + Alltrim(cVencAW))	,Nil}) //REGRA ADICIONADA DIA 15 DO MES SUBSEQUENTE.
            aAdd(aTitulo, {"E2_VALOR"   , oJsonBody["DADOS"]["VALOR"]									,Nil})
            aAdd(aTitulo, {"E2_CONTAD"  , oJsonBody["DADOS"]["CONTACONTABIL"]							,Nil})
            aAdd(aTitulo, {"E2_HIST"    , oJsonBody["DADOS"]["HISTORICO"]								,Nil})
            aAdd(aTitulo, {"E2_CCUSTO"  , oJsonBody["DADOS"]["CENTROCUSTO"]								,NIL})
            aAdd(aTitulo, {"E2_ITEMCTA" , oJsonBody["DADOS"]["ITEMCONTABIL"]							,NIL})
            aAdd(aTitulo, {"E2_MOEDA"   , 1																,Nil})
            aAdd(aTitulo, {"E2_XIDAW"   , Val(cHeaderID)                        						,NIL})
            /* ------------------- CAMPOS ESPECIFICOS CAOA ------------------- */
            aAdd(aTitulo, { "E2_XTPSAP" , (cAliasSE2)->SE2TIPOCAOA   									,NIL})
            //aAdd(aTitulo, { "E2_XTNATUR", (cAliasSE2)->SE2NATUREZA          							,NIL})
            aAdd(aTitulo, { "E2_XWFAPV" , (cAliasSE2)->SE2WFAPV			        						,NIL})
            aAdd(aTitulo, { "E2_XATRIBU", oJsonBody["DADOS"]["ATRIBUICAO"]								,NIL})
            aAdd(aTitulo, { "E2_XSISLEG", oJsonBody["DADOS"]["SISTEMAORIGEM"]							,NIL})
            aAdd(aTitulo, { "E2_XDTORIG", CtoD(oJsonBody["DADOS"]["DTHRLEGADO"])						,NIL})
            aAdd(aTitulo, { "E2_XUSRORI", oJsonBody["DADOS"]["USERLEGADO"]								,NIL})
            aAdd(aTitulo, { "E2_XCHASSI", oJsonBody["DADOS"]["CHASSI"]									,NIL})
            aAdd(aTitulo, { "E2_XPLACA" , oJsonBody["DADOS"]["PLACA"]									,NIL})
			/* ------------------ MELHORIA SOLICITADA - 01/10/2025 ------------------ */
			aAdd(aTitulo, { "E2_XBLOCKP" , "A"															,NIL})
			aAdd(aTitulo, { "E2_ORIGEM" , "AUTOWARE"													,NIL})
        

            //DbSelectArea("SE2")
            //DbSetOrder(1)
            //// INDICE 1 - E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA
            //DbSeek(xFilial("SE2")+(cAliasSE2)->SE2PREFIXO+(cAliasSE2)->SE2NUM+(cAliasSE2)->SE2PARCELA+(cAliasSE2)->SE2TIPO+(cAliasSE2)->SE2FORNECE+(cAliasSE2)->SE2LOJA) //Alteração deve ter o registro SE2 posicionado

            DbSelectArea("SE2")
            //DbSetOrder(18)    // BASE LOCAL - 18
            //DbSetOrder(20)  // BASE CAOA - 20
            SE2->(DbOrderNickName("ID230SE2A")) //E2_FILIAL+E2_XIDAW
            DbSeek(xFilial("SE2")+cHeaderID) // FILIAL + ID INTEGRACAO
			
			Begin Transaction
				
				MsExecAuto( { |x,y,z| FINA050(x,y,z)}, aTitulo,, 4)  // 3 - Inclusao, 4 - Alteração, 5 - Exclusão

				//Se houve erro, mostra o erro ao usuÃ¡rio e desarma a transaÃ§Ã£o
				If lMsErroAuto

					// Cria um diretório para gravar o arquivo de erro
					FwMakeDir('\xrest_errors\')

					cFileError := 'error_' + dToS(Date()) + '_' + StrTran(Time(), ':', '') + '.log'

					// Grava o arquivo de erro e obtém seu conteúdo
					cMessage := MostraErro('/xrest_errors', cFileError)

					// Apaga o arquivo de erro
					fErase('\xrest_errors\' + cFileError)

					aAdd(aRet, {.F.,cMessage})
			
				Else
					
					cMessage := "Titulo alterado com sucesso ID {"+cHeaderID+"}."
					
					aAdd(aRet, {.T.,cMessage})

				EndIf

			End Transaction

        ENDIF

        (cAliasSE2)->(DbCloseArea())

    //EXCLUSAO - OPCAO - 5
    ELSEIF nOpcao = 5

        DbSelectArea("SE2")
        //DbSetOrder(18)    // BASE LOCAL - 18
        //DbSetOrder(20)  // BASE CAOA - 20
        SE2->(DbOrderNickName("ID230SE2A")) //E2_FILIAL+E2_XIDAW
        DbSeek(xFilial("SE2")+cHeaderID) // FILIAL + ID INTEGRACAO

        aTitulo := {}
        aAdd(aTitulo, {"E2_PREFIXO", SE2->E2_PREFIXO	,Nil})
        aAdd(aTitulo, {"E2_NUM",     SE2->E2_NUM     	,Nil})
        aAdd(aTitulo, {"E2_PARCELA", SE2->E2_PARCELA    ,Nil})
        aAdd(aTitulo, {"E2_TIPO",    SE2->E2_TIPO		,Nil})
        aAdd(aTitulo, {"E2_NATUREZ", SE2->E2_NATUREZ    ,Nil})
        aAdd(aTitulo, {"E2_FORNECE", SE2->E2_FORNECE	,Nil})
        aAdd(aTitulo, {"E2_LOJA",    SE2->E2_LOJA		,Nil})
        
		Begin Transaction

			MsExecAuto( { |x,y,z| FINA050(x,y,z)}, aTitulo,, 5)  // 3 - Inclusao, 4 - Alteração, 5 - Exclusão
			
			//Se houve erro, mostra o erro ao usuario e desarma a transacao
			If lMsErroAuto

				// Cria um diretório para gravar o arquivo de erro
				FwMakeDir('\xrest_errors\')

				cFileError := 'error_' + dToS(Date()) + '_' + StrTran(Time(), ':', '') + '.log'

				// Grava o arquivo de erro e obtém seu conteúdo
				cMessage := MostraErro('/xrest_errors', cFileError)

				// Apaga o arquivo de erro
				fErase('\xrest_errors\' + cFileError)

				aAdd(aRet, {.F.,cMessage})
		
			Else
				
				cMessage := "Titulo deletado com sucesso ID {"+cHeaderID+"}."
				
				aAdd(aRet, {.T.,cMessage})

			EndIf

		End Transaction

    ENDIF

Return aRet

//Funcao para retornar Errorblock
Static Function CtlErrEx(oErroArq)

	Local nI := 2

	If oErroArq:GenCode > 0
		cErroRot := '(' + Alltrim(Str(oErroArq:GenCode)) + ') : ' + AllTrim(oErroArq:Description) + " | "
	EndIf  
	Do While (!Empty(ProcName(ni)))
		cErroRot += Trim(ProcName(ni)) + "(" + Alltrim(Str(ProcLine(ni))) + ") | " 
		ni ++
	EndDo      
    //Caso for falso positivo desarma transação          
	If Intransact()
		cErroRot += "Transacao desarmada | "
		Disarmtransaction()
	EndIf
    BREAK

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} xPrcZAW
Reprocessa um registro da ZAW reexecutando FINA050 via fExecTit
e atualizando o mesmo RecNo (nao inclui linha nova).

@type function
@author Pedro Oliveira
@since 01/09/2026
@version 1.0.0
@param nRecZAW, numeric, RecNo da ZAW
@return array, {lOk, cMsg}
/*/
//-------------------------------------------------------------------
User Function xPrcZAW(nRecZAW)

	Local aArea   := FWGetArea()
	Local aExec   := {}
	Local aRet    := {.F., ""}
	Local cHeader := ""
	Local cJson   := ""
	Local cJsonR  := ""
	Local cMsg    := ""
	Local cStatus := ""
	Local cTipo   := ""
	Local nIDInt  := 0
	Local nOpcao  := 0
	Local oJson   := Nil

	Default nRecZAW := 0

	If nRecZAW <= 0
		Return {.F., "RecNo invalido."}
	EndIf

	DbSelectArea("ZAW")
	ZAW->(DbGoTo(nRecZAW))

	If ZAW->(Eof()) .Or. ZAW->(RecNo()) <> nRecZAW
		FWRestArea(aArea)
		Return {.F., "Registro ZAW nao localizado."}
	EndIf

	cStatus := AllTrim(ZAW->ZAW_STATUS)
	If cStatus <> "E"
		FWRestArea(aArea)
		Return {.F., IIf(cStatus == "I", "Registro ja integrado com sucesso.", "Status nao permitido para reprocessar.")}
	EndIf

	cTipo  := AllTrim(ZAW->ZAW_TIPO)
	nIDInt := ZAW->ZAW_IDINT
	cJson  := ZAW->ZAW_JSON

	Do Case
		Case cTipo == "INCLUIR_TITULO_PAG"
			nOpcao := 3
		Case cTipo == "ALTERAR_TITULO_PAG"
			nOpcao := 4
		Case cTipo == "EXCLUIR_TITULO_PAG"
			nOpcao := 5
		Otherwise
			FWRestArea(aArea)
			Return {.F., "Tipo nao suportado para reprocessar: " + cTipo}
	EndCase

	oJson := JsonObject():New()
	If !Empty(AllTrim(cValToChar(cJson)))
		oJson:fromJson(cJson)
	EndIf

	If nOpcao <> 5 .And. ValType(oJson["DADOS"]) != "J"
		FreeObj(oJson)
		FWRestArea(aArea)
		Return {.F., "Json invalido. (Estrutura DADOS)"}
	EndIf

	cHeader := AllTrim(cValToChar(Int(nIDInt)))

	If nOpcao == 3
		aExec := fExecTit(oJson, nIDInt, 0, 3)
	Else
		aExec := fExecTit(oJson, nIDInt, cHeader, nOpcao)
	EndIf

	If ValType(aExec) != "A" .Or. Len(aExec) == 0 .Or. aExec[1,1] == Nil
		aExec := {}
		aAdd(aExec, {.F., "Erro na rotina automatica do titulo. {FINA050}"})
	EndIf

	cMsg := aExec[1,2]
	cMsg := FwNoAccent(cMsg)
	cMsg := StrTran(StrTran(cMsg, Chr(13), " "), Chr(10), " ")
	cMsg := StrTran(cMsg, '"', "'")

	If aExec[1,1] == .T.
		cStatus := "I"
		aRet    := {.T., cMsg}
	Else
		cStatus := "E"
		aRet    := {.F., cMsg}
	EndIf

	cJsonR := "{" + CRLF
	cJsonR += '	"Status": "' + IIf(cStatus == "I", "OK", "Erro") + '",' + CRLF
	cJsonR += '	"Tipo": "' + cTipo + '",' + CRLF
	cJsonR += '	"Mensagem": "' + cMsg + '",' + CRLF
	cJsonR += '	"ID": "' + cHeader + '"' + CRLF
	cJsonR += "}" + CRLF

	DbSelectArea("ZAW")
	ZAW->(DbGoTo(nRecZAW))
	If RecLock("ZAW", .F.)
		ZAW->ZAW_STATUS := cStatus
		ZAW->ZAW_DESCST := IIf(cStatus == "I", "Integrado com Sucesso", "Erro Integracao")
		ZAW->ZAW_DTINT  := Date()
		ZAW->ZAW_HRINT  := Time()
		ZAW->ZAW_USER   := UsrRetName(RetCodUsr())
		ZAW->ZAW_JSONR  := cJsonR
		ZAW->(MsUnlock())
	Else
		aRet := {.F., "Nao foi possivel atualizar o registro ZAW."}
	EndIf

	FreeObj(oJson)
	FWRestArea(aArea)

Return aRet
