#include "totvs.ch"
#include "protheus.ch"
#include "topconn.ch"
#include "tbiconn.ch"
#include "xmlxfun.ch"

/*/{Protheus.doc} CMVSAP01
Integracao de Clientes com SAP
@type function
@version 1.00 
@author desconhecido
@since 00/00/0000
@param aParam, array, [Empresa, Filial, Recno para Reprocessamento]
/*/
user function CMVSAP02(aParam as array)
	
	Local   oWsdl              := ""
	Local   cQry 	           := ""
	Local   cAliasQry          := ""
	Local   cUser              := ""
	Local   cPass	           := ""
	Local   cURLProxy          := ""
	Local   nPortProxy         := ""
	Local   cUserProxy         := ""
	Local   cPassProxy         := ""
	Local   cUrl               := ""
	Local   cHeadRet           := ""
	Local   cAutorizat         := ""
	Local   cTimeIni           := ""
	Local   cTimeFin           := ""
	Local   cTimeProc          := ""
	Local   nStatuHttp         := 0
	Local   nTimeOut           := 120
	Local   nDiasErro 	       := 0
	Local   nDiasAguar 	       := 0
	Local   nRecRep            := 0
	Local   aOps               := {}
	Local   aHeadOut           := {}
	Local   cEmpJob            := ""
	Local   cFilJob            := ""
	Local   xPostRet	       := nil
	Local   cHttpError 	       := ""
	Local   cMsgSoap           := ""
	
	Private lIsBlind           := IsBlind() .OR. Type("__LocalDriver") == "U"
	Private lIsSAPJob          := FWIsInCallStack("U_ZJOBSAP01")
	Private lMsgConOut        := .F.

	If !Empty(aParam)
		If ValType(aParam[1][1]) == "C"
			cEmpJob := aParam[1][1]
		Endif	
		If ValType(aParam[1][2]) == "C"
			cFilJob := aParam[1][2]
		Endif
		If ValType(aParam[1][3] ) == "N"
			nRecRep := aParam[1][3]
		Endif

		IF lIsBlind .AND. !lIsSapJob
			RpcSetType(3)
			If !RpcSetEnv( cEmpJob , cFilJob )
				fMsgConOut("[CMVSAP02] Erro na abertura da filial(" + cFilJob + ") e grupo de empresa(" + cEmpJob + ") : " + DTOC(Date()) + " - " + TIME() )
				RpcClearEnv()
				Return
			EndIf

			IF nRecRep == 0
				If !LockByName("CMVSAP02") 
					fMsgConOut("JOB já em Execução : CMVSAP02 " + DTOC(dDATABASE) + " - " + TIME() )
					RpcClearEnv()
					Return
				Else
					fMsgConOut("Conexão realizada com sucesso : CMVSAP02 " + DTOC(dDATABASE) + " - " + TIME() )
				EndIf
			ELSE
				fMsgConOut("Conexão realizada com sucesso : CMVSAP02 " + DTOC(dDATABASE) + " - " + TIME() )
			ENDIF
		EndIF
	Endif		 
	
	cUser	   := AllTrim( SuperGetMv( "CAOASAPUSE"	, , "USER_TOTVS"		) )	// Usuario para autenticacao no WS SAP
	cPass	   := AllTrim( SuperGetMv( "CAOASAPPAS"	, , "Assa@caoa1"		) )	// Senha para autenticao no WS SAP
	cURLProxy  := AllTrim( SuperGetMv( "CAOAPROXY"	, , "proxy.caoa.local"		) )	// Usuario Proxy da Rede Caoa
	nPortProxy := SuperGetMv( "CAOAPORT"	, , 8080 )								// Porta Proxy da Rede Caoa
	cUserProxy := AllTrim( SuperGetMv( "CAOAPROUSE"	, , "T-RODRIGO.SALOMAO"	) )	// Usuario do Proxy
	cPassProxy := AllTrim( SuperGetMv( "CAOAPROPAS"	, , "caoa2019**"		) )	// Senha do Proxy
	cUrl	   := AllTrim( SuperGetMv( "CAOASAP02A"	, , "http://10.120.40.141:53400/dir/wsdl?p=ic/97d120e0442d33278268b0eccac3643c") )
	nDiasErro  := SuperGetMv( "CAOASAP01C"	, , 3 )  // qtde de dias para reprocessar registros com status de erro
	nDiasAguar := SuperGetMv( "CAOASAP01D"	, , 3 )  // qtde de dias para reprocessar registros com status de aguardando
	cFilSA1    := FWxFilial("SA1")
	cFilSYA    := FWxFilial("SYA")
	lMsgConOut := SuperGetMv("CAOASAP01G", , .F.)

	cQry := " SELECT "
	cQry += "      SZ7.Z7_FILIAL "
	cQry += "    , SZ7.Z7_CLIFOR"
	cQry += "    , SZ7.Z7_DOCORI"
	cQry += "    , SZ7.Z7_LOJA"
	cQry += "    , SZ7.Z7_LOTEINC"
	cQry += "    , SZ7.Z7_RECORI"
	cQry += "    , SZ7.Z7_SERORI"
	cQry += "    , SZ7.Z7_TIPONF"
	cQry += "    , SZ7.Z7_XCHAVE"
	cQry += "    , SZ7.Z7_XDTINC"
	cQry += "    , SZ7.Z7_XLOTE"
	cQry += "    , SZ7.Z7_XOPESAP"
	cQry += "    , SZ7.Z7_XSEQUEN"
	cQry += "    , SZ7.Z7_XSTATUS"
	cQry += "    , SZ7.Z7_XTABELA"
	cQry += "    , SZ7.R_E_C_N_O_ SZ7_RECNO "
	cQry += " FROM "
	cQry += "    " + RetSqlName("SZ7") + " SZ7 "
	cQry += " WHERE "
	cQry += "       SZ7.Z7_XTABELA = 'SA1' "
	cQry += "	AND SZ7.D_E_L_E_T_ <> '*' "
	
	If nRecRep == 0
		cQry += " AND (SZ7.Z7_XSTATUS = 'P' OR (SZ7.Z7_XSTATUS = 'E' AND SZ7.Z7_XDTINC >= '" + DToS(dDataBase - nDiasErro) + "')) "
	Else
		cQry += " AND SZ7.R_E_C_N_O_ = " + cValToChar(nRecRep) + " AND (SZ7.Z7_XSTATUS = 'P' OR SZ7.Z7_XSTATUS = 'E') "
	EndIf

	cAliasQry := GetNextAlias()
	cQry      := ChangeQuery(cQry)

	MPSysOpenQuery(cQry, cAliasQry)

	DBSelectArea(cAliasQry)

	SYA->(dbSetOrder(1))
	SA1->(dbSetOrder(1))

	While (cAliasQry)->(!Eof())
		
		cAutorizat := encode64( AllTrim( cUser ) + ":" + AllTrim( cPass ) )

		aAdd(aHeadOut, 'Content-Type: text/xml; charset=UTF-8'								)
		aAdd(aHeadOut, 'SOAPAction: http://sap.com/xi/WebService/soap1.1'					)
		aAdd(aHeadOut, 'User-Agent: Mozilla/4.0 (compatible; Protheus ' + GetBuild() + ')'	)
		aAdd(aHeadOut, 'Authorization: Basic ' + cAutorizat									)

		cTimeIni 	:= time()
		xPostRet	:= httpQuote( cUrl /*<cUrl>*/, "GET" /*<cMethod>*/, /*[cGETParms]*/, /*[cPOSTParms]*/, nTimeOut /*[nTimeOut]*/, aHeadOut /*[aHeadStr]*/, @cHeadRet /*[@cHeaderRet]*/ )
		nStatuHttp	:= 0
		nStatuHttp	:= httpGetStatus(@cHttpError)
		cTimeFin	:= time()
		cTimeProc	:= elapTime( cTimeIni, cTimeFin )

		fMsgConOut(" [SAP] [CMVSAP02] * * * * * Status da integracao * * * * *")
		fMsgConOut(" [SAP] [CMVSAP02] Inicio.......................: " + cTimeIni + " - " + dToC( dDataBase ) )
		fMsgConOut(" [SAP] [CMVSAP02] Fim..........................: " + cTimeFin + " - " + dToC( dDataBase ) )
		fMsgConOut(" [SAP] [CMVSAP02] Tempo de Processamento.......: " + cTimeProc )
		fMsgConOut(" [SAP] [CMVSAP02] URL..........................: " + cUrl)
		fMsgConOut(" [SAP] [CMVSAP02] HTTP Method..................: " + "GET" )
		fMsgConOut(" [SAP] [CMVSAP02] Status Http (200 a 299 ok)...: " + AllTrim( str( nStatuHttp ) ) )
		fMsgConOut(" [SAP] [CMVSAP02] Retorno......................: " + AllTrim( xPostRet ) )
		fMsgConOut(" [SAP] [CMVSAP02] * * * * * * * * * * * * * * * * * * * * ")
		
		if nStatuHttp >= 200 .and. nStatuHttp <= 299
			memoWrite( "\" + funName() + ".wsdl", xPostRet )

			// Cria o objeto da classe TWsdlManager
			oWsdl := TWsdlManager():New()
				oWsdl:bNoCheckPeerCert  := .T.
				oWsdl:lEnableOptAttr	:= .T.	// Habilita no comando SOAP de envio os atributos opcionais.
				oWsdl:lCheckInput		:= .F.	// Define se vai verificar as ocorrências dos parâmetros de entrada da mensagem SOAP que será enviada, quando essa não for uma mensagem personalizada.
				oWsdl:lUseNSPrefix		:= .T.	// Define se vai usar prefixo de namespace antes dos nomes das tags na mensagem SOAP que será enviada.
				oWsdl:nTimeout          := 180

			oWsdl:SetAuthentication( cUser, cPass )
			lOk := oWsdl:GetAuthentication( cUser, cPass )
			if !lOk
				MsgStop( oWsdl:cError , "SetAuthentication ERROR" )
				fCloseFun(cAliasQry)
				Return
			endif

			// Faz o parse de uma URL
			xRet := oWsdl:ParseFile( "\" + funName() + ".wsdl" )
			If !xRet
				fMsgConOut( "Erro: " + oWsdl:cError )
				fCloseFun(cAliasQry)
				Return
			EndIf

			aOps := oWsdl:ListOperations()
			If Len( aOps ) == 0
				fMsgConOut( "Erro: " + oWsdl:cError )
				fCloseFun(cAliasQry)
				Return
			EndIf

			// Define a operação
			xRet := oWsdl:SetOperation( aOps[3][1] ) // "CriaCliente"
			If !xRet 
				fMsgConOut( "Erro: " + oWsdl:cError )
				fCloseFun(cAliasQry)
				Return
			EndIf

			aComplex := oWsdl:NextComplex()
			while ValType( aComplex ) == "A"

				nOccurs := 1

				xRet := oWsdl:SetComplexOccurs( aComplex[1], nOccurs )
				If xRet == .F.
					fMsgConOut( "Erro ao definir elemento " + aComplex[2] + ", ID " + cValToChar( aComplex[1] ) + ", com " + cValToChar( nOccurs ) + " ocorrencias" )
					fCloseFun(cAliasQry)
					Return
				EndIf

				aComplex := oWsdl:NextComplex()
			EndDo

			aSimple := oWsdl:SimpleInput()

			// posiciona cliente
			If SA1->(MsSeek(cFilSA1+AllTrim((cAliasQry)->Z7_XCHAVE)))
				If SA1->A1_MSBLQL == "1"
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Atenção, Cliente não esta bloqueado, código: " + AllTrim((cAliasQry)->Z7_XCHAVE))
					(cAliasQry)->(dbSkip())
					LOOP
				Endif
			Else
				U_ZF19GENSAP((cAliasQry)->Z7_XCHAVE,"N","Cliente excluído: " + AllTrim((cAliasQry)->Z7_XCHAVE),"SA1")
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf
			
			SYA->(MsSeek(cFilSYA + SA1->A1_PAIS))
			
			// Define o valor de cada parâmeto necessário
			nPos := aScan( aSimple, {|aVet| aVet[2] == "sistema" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], "TOTVS" )	//sistema
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)	
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf

			nPos := aScan( aSimple, {|aVet| aVet[2] == "data" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], left( fwTimeStamp( 5 ) , 10 ) )	//data
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf

			nPos := aScan( aSimple, {|aVet| aVet[2] == "hora" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], Time() )	//hora
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf

			nPos := aScan( aSimple, {|aVet| aVet[2] == "idLote" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(Str(Val((cAliasQry)->Z7_XLOTE))))	//idLote
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf

			// TAG grupoDeClientes AGUARDANDO DEFINICAO
			nPos := aScan( aSimple, {|aVet| aVet[2] == "grupoDeClientes" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim( SA1->A1_CODSEG ))	//grupoDeClientes
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf

			nPos := aScan( aSimple, {|aVet| aVet[2] == "codigoClienteParceiro" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA1->A1_COD + SA1->A1_LOJA))	//codigoClienteParceiro
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf			

			nPos := aScan( aSimple, {|aVet| aVet[2] == "numeroAntigoConta" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], " ")	//numeroAntigoConta
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf

			nPos := aScan( aSimple, {|aVet| aVet[2] == "grupoContasCliente" } )

			if SA1->A1_PESSOA == "F"
				xRet := oWsdl:SetValue( aSimple[nPos][1], "ZCPF")	//grupoContasCliente
			else
				xRet := oWsdl:SetValue( aSimple[nPos][1], "ZCPJ")	//grupoContasCliente
			endif

			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf

			nPos := aScan( aSimple, {|aVet| aVet[2] == "CNPJ" } )
			if SA1->A1_PESSOA == "J"
				xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA1->A1_CGC ))
			else
				xRet := oWsdl:SetValue( aSimple[nPos][1], " " )
			endif

			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf

			nPos := aScan( aSimple, {|aVet| aVet[2] == "CPF" } )
			if SA1->A1_PESSOA == "F"
				xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA1->A1_CGC ))
			else
				xRet := oWsdl:SetValue( aSimple[nPos][1], "***" )
			endif
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf

			nPos := aScan( aSimple, {|aVet| aVet[2] == "inscricaoEstadual" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], Iif(Empty(SA1->A1_INSCR),'ISENTO',AllTrim(SA1->A1_INSCR)))	//inscricaoEstadual
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf	

			nPos := aScan( aSimple, {|aVet| aVet[2] == "registroEstrangeiro" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], IIf(SA1->A1_PESSOA == "F" .and. SA1->A1_TIPO=="X","01"," "))	//registroEstrangeiro
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf	

			nPos := aScan( aSimple, {|aVet| aVet[2] == "nome1" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(Substr(SA1->A1_NOME,1,35)))	//nome1
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf										

			nPos := aScan( aSimple, {|aVet| aVet[2] == "nome2" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(Substr(SA1->A1_NREDUZ,1,35)))	//nome2
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf										

			nPos := aScan( aSimple, {|aVet| aVet[2] == "telefone1" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], SA1->A1_TEL )	//telefone1
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf

			nPos := aScan( aSimple, {|aVet| aVet[2] == "telefoneCelular" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], SA1->A1_TEL)	//telefoneCelular
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf

			nPos := aScan( aSimple, {|aVet| aVet[2] == "email" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], SA1->A1_EMAIL)	//email
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf

			if !empty( SA1->A1_END )
				nPos := aScan( aSimple, {|aVet| aVet[2] == "rua" } )
				xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA1->A1_END))	//rua
				If !xRet
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
					(cAliasQry)->(dbSkip())
					LOOP
				EndIf
			EndIf

			nPos := aScan( aSimple, {|aVet| aVet[2] == "numeroRua" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], xNumRua(SA1->A1_END))	//numeroRua 
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf	

			nPos := aScan( aSimple, {|aVet| aVet[2] == "complemento" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], Substr(SA1->A1_COMPLEM,1,10))	//complemento 
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf	

			nPos := aScan( aSimple, {|aVet| aVet[2] == "bairro" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA1->A1_BAIRRO))	//bairro 
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf	

			nPos := aScan( aSimple, {|aVet| aVet[2] == "codigoPostal" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], TRANSFORM( SA1->A1_CEP , PesqPict( 'SA1' , 'A1_CEP' ) ) )	//codigoPostal 
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf

			if !empty( SA1->A1_MUN )
				nPos := aScan( aSimple, {|aVet| aVet[2] == "cidade" } )
				xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA1->A1_MUN))	//cidade 
				If !xRet
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
					(cAliasQry)->(dbSkip())
					LOOP
				EndIf
			EndIf

			if !empty( SA1->A1_EST )
				nPos := aScan( aSimple, {|aVet| aVet[2] == "regiao" } )
				xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA1->A1_EST))	//regiao 
				If !xRet
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
					(cAliasQry)->(dbSkip())
					LOOP
				EndIf
			EndIf

			if !empty( SA1->A1_PAIS )
				nPos := aScan( aSimple, {|aVet| aVet[2] == "pais" } )
				if SA1->A1_EST <> "EX"
					xRet := oWsdl:SetValue( aSimple[nPos][1], left( SYA->YA_SIGLA , 2 ) )	//pais
				else
					xRet := oWsdl:SetValue( aSimple[nPos][1], SYA->YA_SIGLA )	//pais
				endif
				If !xRet
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
					(cAliasQry)->(dbSkip())
					LOOP
				EndIf
			EndIf

			nPos := aScan( aSimple, {|aVet| aVet[2] == "classificacaoClientes" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], "01")	//classificacaoClientes 
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf		

			nPos := aScan( aSimple, {|aVet| aVet[2] == "idioma" } )

			if SA1->A1_EST <> "EX"
				xRet := oWsdl:SetValue( aSimple[nPos][1], "P")	//idioma
			else
				xRet := oWsdl:SetValue( aSimple[nPos][1], " ")	//idioma
			endif
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf				

			if SA1->A1_PESSOA == "F" .AND. !empty( SA1->A1_DTNASC )
				nPos := aScan( aSimple, {|aVet| aVet[2] == "dataNascimento" } )
				xRet := oWsdl:SetValue( aSimple[nPos][1], left( fwTimeStamp( 5 , SA1->A1_DTNASC ) , 10 ) )	//dataNascimento
				If !xRet
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
					(cAliasQry)->(dbSkip())
					LOOP
				EndIf				
			endif

			if !empty( SA1->A1_SUFRAMA )
				nPos := aScan( aSimple, {|aVet| aVet[2] == "suframa" } )
				xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA1->A1_SUFRAMA))	//suframa 
				If !xRet
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
					(cAliasQry)->(dbSkip())
					LOOP
				EndIf
			EndIf

			nPos := aScan( aSimple, {|aVet| aVet[2] == "moeda" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], "BRL")	//moeda 
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf	

			nPos := aScan( aSimple, {|aVet| aVet[2] == "contribuinteICMS" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], Iif(SA1->A1_PESSOA == 'J','1','9')) //contribuinteICMS 
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf		

			if !empty( SA1->A1_CONTA )
				nPos := aScan( aSimple, {|aVet| aVet[2] == "contaCliente" } )
				xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA1->A1_CONTA)) //contaCliente 
				If !xRet
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
					(cAliasQry)->(dbSkip())
					LOOP
				EndIf
			EndIf

			//VER REGRA NO CLIENTE
			nPos := aScan( aSimple, {|aVet| aVet[2] == "classificacaoFiscalCliente" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], "1") //classificacaoFiscalCliente 
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf			

			If lMsgfMsgConOut
				// Exibe a mensagem que será enviada
				cMsgSoap := ""
				cMsgSoap := oWsdl:GetSoapMsg()

				if lMsgConOut
					MemoWrite( "\cSoapSA1.txt", cMsgSoap )
				EndIf
			EndIf
			fMsgConOut( cMsgSoap )

			cMsgSoap	:= strTran( cMsgSoap , '<CPF>***</CPF>'	, '<CPF/>' )
			cMsgSoap	:= fwNoAccent( cMsgSoap )
			cMsgSoap	:= encodeUtf8( cMsgSoap )

			// Envia a mensagem SOAP ao servidor
			xRet := oWsdl:SendSoapMsg( cMsgSoap /*cMsg*/)

			if !xRet 
				fMsgConOut( "Erro: " + oWsdl:cError )
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro: " + oWsdl:cError,cMsgSoap)
			else
				if lMsgfMsgConOut
					// Recupera os elementos de retorno, já parseados
					cResp := ""
					cResp := oWsdl:GetParsedResponse()

					If lMsgConOut
						MemoWrite( "\response.txt", cResp )
					EndIf
				EndIf

				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"A",cResp,cMsgSoap)
			endif
		else
			U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Conxao Erro: " +AllTrim( str( nStatuHttp )) + " -- " + AllTrim( cHttpError )  ,cMsgSoap)
		endif
		(cAliasQry)->(dbSkip())	
	EndDo

	IF lIsBlind .AND. !lIsSapJob
		fMsgConOut("Conexão finalizada com sucesso : CMVSAP02 " + DTOC(dDATABASE) + " - " + TIME() )
	Endif	

	fCloseFun(cAliasQry)
Return

/*/{Protheus.doc} xNumRua
Tratamento do campo número do endereço, onde é feita a extração do número da rua, caso o campo venha preenchido com o nome da rua + número, separados por vírgula. Exemplo: "Rua ABC, 123", onde será extraído apenas o número "123". Caso o campo venha preenchido apenas com o nome da rua, sem número, ou esteja vazio, será retornado "SN" (Sem Número).
@type function
@version 1.00
@author indefinido
@since 00/00/0000
@param cCpoRua, character, Valor do campo Rua
@return character, Numero da rua extraído do campo de endereço ou "SN" caso não seja possível extrair um número.
/*/
Static Function xNumRua(cCpoRua)

	aStr := StrTokArr2(cCpoRua, ",")
	If Len(aStr)>1
		cText := AllTrim(aStr[2])
	Else
		cText:= "SN"
	EndIf

Return (cText)

/*/{Protheus.doc} xCMVSA02
chamada via job por arquivo .INI
@type function
@version 1.00
@author indefinido
@since 00/00/0000
@param xParam1, character, Grupo de Empresa
@param xParam2, character, Filial
@param xParam3, character, recno do registro a ser processado
/*/
User Function xCMVSA02(xParam1 as character, xParam2 as character, xParam3 as character)

	Default xParam1 := '01'
	Default xParam2 := '2010022001'
	Default xParam3 := '1023159'

	U_CMVSAP02({{xParam1,xParam2,Val(xParam3)}})

Return()

/*/{Protheus.doc} fMsgConOut
Exibe ou nao a mensagem no console, conforme configuração do MV CAOASAP01G
@type function
@version 1.00
@author Luiz Alves Felizardo
@since 23/04/2026
@param cMsg, character, Mensagem a ser exibida no console
/*/
Static Function fMsgConOut(cMsg as Character)
	If lMsgConOut
		ConOut(cMsg)
	EndIf
Return

/*/{Protheus.doc} fCloseFun
Fecha os alias e se necessario reseta conexao RPC
@type function
@type function
@version 1.00 
@author desconhecido
@since 00/00/0000
@param cAliasQry, character, Alias do cursor a ser fechado
@param cFilSav, character, Filial antes de processar a integracao
@param cFilAtu, character, Filial atual
/*/
Static Function fCloseFun(cAliasQry as character, cFilSav as character, cFilAtu as character)

	Default cAliasQry := ""
	Default cFilAtu   := cFilAnt
	Default cFilSav   := cFilAnt

	If Select(cAliasQry) > 0
		(cAliasQry)->(DBCloseArea())
	EndIf

	If lIsBlind .AND. !lIsSapJob
		RpcClearEnv()
	EndIf

	If cFilSav != cFilAtu
		OpenFile(cEmpAnt + cFilSav)
	EndIf
Return
