#include "totvs.ch"
#include "protheus.ch"
#include "topconn.ch"
#include "tbiconn.ch"
#include "xmlxfun.ch"

/*/{Protheus.doc} CMVSAP01
Integracao SAP
@type function
@version 1.00 
@author desconhecido
@since 00/00/0000
@param aParam, array, [Empresa, Filial, Recno para Reprocessamento]
/*/
User Function CMVSAP01(aParam as Array)
	
	Local   oWsdl          := Nil
	Local   cQry		   := ""
	Local   cUser		   := ""
	Local   cPass		   := ""
	Local   cURLProxy	   := ""
	Local   nPortProxy	   := ""
	Local   cUserProxy	   := ""
	Local   cPassProxy	   := ""
	Local   cUrl		   := ""
	Local   cHeadRet	   := ""
	Local   cAutorizat	   := ""
	Local   cTimeIni	   := ""
	Local   cTimeFin	   := ""
	Local   cTimeProc	   := ""
	Local   nStatuHttp	   := 0
	Local   nTimeOut	   := 120
	Local   nDiasErro 	   := 0
	Local   nDiasAguar 	   := 0
	Local   aOps		   := {}
	Local   aHeadOut	   := {}
	Local   xPostRet	   := nil																																																																																									
	Local   nRecRep 	   := 0
	Local   cEmpJob 	   := ""
	Local   cFilJob 	   := ""
	Local   cHttpError     := ""	
	Local   cMsgSoap       := ""

	Private cAliasQry      := ""
	Private lIsBlind       := IsBlind() .OR. Type("__LocalDriver") == "U"
	Private lIsSAPJob      := FWIsInCallStack("U_ZJOBSAP01")
	Private lMsgConOut     := SuperGetMv("CAOASAP01G", , .F.)
	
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

		IF lIsBlind .AND. !lIsSAPJob
			RpcSetType(3)
			If !RpcSetEnv( cEmpJob , cFilJob )
				fMsgConOut("[ZJOBSAP01] Erro na abertura da filial(" + cFilJob + ") e grupo de empresa(" + cEmpJob + ") : " + DTOC(Date()) + " - " + TIME() )
				RpcClearEnv()
				Return
			EndIf

			IF nRecRep == 0
				If !LockByName("CMVSAP01") 
					fMsgConOut("JOB já em Execução : CMVSAP01 " + DTOC(dDATABASE) + " - " + TIME() )
					RpcClearEnv()
					Return
				Else
					fMsgConOut("Conexão realizada com sucesso : CMVSAP01 " + DTOC(dDATABASE) + " - " + TIME() )
				EndIf
			ELSE
				fMsgConOut("Conexão realizada com sucesso : CMVSAP01 " + DTOC(dDATABASE) + " - " + TIME() )
			ENDIF
		EndIF
	Endif		 

	cUser	   := AllTrim(SuperGetMv("CAOASAPUSE", , "USER_TOTVS"		 ))	// Usuario para autenticacao no WS SAP
	cPass	   := AllTrim(SuperGetMv("CAOASAPPAS", , "Assa@caoa1"		 ))	// Senha para autenticao no WS SAP
	cURLProxy  := AllTrim(SuperGetMv("CAOAPROXY" , , "proxy.caoa.Local"  ))	// Usuario Proxy da Rede Caoa
	nPortProxy := SuperGetMv("CAOAPORT", , 8080)						    // Porta Proxy da Rede Caoa
	cUserProxy := AllTrim(SuperGetMv("CAOAPROUSE", , "T-RODRIGO.SALOMAO" ))	// Usuario do Proxy
	cPassProxy := AllTrim(SuperGetMv("CAOAPROPAS", , "caoa2019**"		 ))	// Senha do Proxy
	cUrl	   := AllTrim(SuperGetMv("CAOASAP01A", , "http://10.120.40.141:53400/dir/wsdl?p=ic/9f324344323d391792946bbd98bd4139"))
	nDiasErro  := SuperGetMv("CAOASAP01C", , 3)  // qtde de dias para reprocessar registros com status de erro
	nDiasAguar := SuperGetMv("CAOASAP01D", , 3)  // qtde de dias para reprocessar registros com status de aguardando
	cFilSA2    := FWxFilial("SA2")
	lMsgConOut := SuperGetMv("CAOASAP01G", , .F.)
	
	SA2->(DBSetOrder(1))

	cQry := " SELECT SZ7.*,SZ7.R_E_C_N_O_ SZ7_RECNO "
	cQry += " FROM " + RetSqlName("SZ7") + " SZ7 "
	cQry += " WHERE "
	cQry += "		SZ7.Z7_XTABELA = 'SA2' "
	cQry += "	AND SZ7.D_E_L_E_T_ <> '*' "
	
	If nRecRep == 0
		cQry += " AND (SZ7.Z7_XSTATUS = 'P' OR (SZ7.Z7_XSTATUS = 'E' AND SZ7.Z7_XDTINC >= '" + dTos( dDataBase - nDiasErro ) + "')) "
	Else
		cQry += " AND SZ7.R_E_C_N_O_ = " + AllTrim(Str(nRecRep)) + " AND (SZ7.Z7_XSTATUS = 'P' OR SZ7.Z7_XSTATUS = 'E' ) "
	EndIf
	
	cAliasQry := GetNextAlias()
	cQry      := ChangeQuery(cQry)

	MPSysOpenQuery(cQry, cAliasQry)

	DBSelectArea(cAliasQry)

	cAutorizat := encode64( AllTrim( cUser ) + ":" + AllTrim( cPass ) )

	aAdd( aHeadOut	, 'Content-Type: text/xml; charset=UTF-8'								)
	aAdd( aHeadOut	, 'SOAPAction: http://sap.com/xi/WebService/soap1.1'					)
	aAdd( aHeadOut	, 'User-Agent: Mozilla/4.0 (compatible; Protheus ' + GetBuild() + ')'	)
	aAdd( aHeadOut	, 'Authorization: Basic ' + cAutorizat									)

	while (cAliasQry)->(!Eof())

		cTimeIni 	:= time()
		xPostRet	:= httpQuote( cUrl /*<cUrl>*/, "GET" /*<cMethod>*/, /*[cGETParms]*/, /*[cPOSTParms]*/, nTimeOut /*[nTimeOut]*/, aHeadOut /*[aHeadStr]*/, @cHeadRet /*[@cHeaderRet]*/ )

		nStatuHttp	:= 0
		nStatuHttp	:= httpGetStatus(@cHttpError)

		cTimeFin	:= time()
		cTimeProc	:= elapTime( cTimeIni, cTimeFin )

		fMsgConOut(" [SAP] [CMVSAP01] * * * * * Status da integracao * * * * *"									)
		fMsgConOut(" [SAP] [CMVSAP01] Inicio.......................: " + cTimeIni + " - " + dToC( dDataBase ) 	)
		fMsgConOut(" [SAP] [CMVSAP01] Fim..........................: " + cTimeFin + " - " + dToC( dDataBase ) 	)
		fMsgConOut(" [SAP] [CMVSAP01] Tempo de Processamento.......: " + cTimeProc 								)
		fMsgConOut(" [SAP] [CMVSAP01] URL..........................: " + cUrl									)
		fMsgConOut(" [SAP] [CMVSAP01] HTTP Method..................: " + "GET" 									)
		fMsgConOut(" [SAP] [CMVSAP01] Status Http (200 a 299 ok)...: " + AllTrim( str( nStatuHttp ) ) 			)
		fMsgConOut(" [SAP] [CMVSAP01] Retorno......................: " + AllTrim( xPostRet ) 					)
		fMsgConOut(" [SAP] [CMVSAP01] * * * * * * * * * * * * * * * * * * * * "									)

		if nStatuHttp >= 200 .and. nStatuHttp <= 299
			memoWrite( "\" + funName() + ".wsdl", xPostRet )

			// Cria o objeto da classe TWsdlManager
			oWsdl := TWsdlManager():New()

			oWsdl:bNoCheckPeerCert 	:= .T.
			oWsdl:lEnableOptAttr	:= .T.	// Habilita no comando SOAP de envio os atributos opcionais.
			oWsdl:lCheckInput		:= .F.	// Define se vai verificar as ocorrências dos parâmetros de entrada da mensagem SOAP que será enviada, quando essa não for uma mensagem personalizada.
			oWsdl:lUseNSPrefix		:= .T.	// Define se vai usar prefixo de namespace antes dos nomes das tags na mensagem SOAP que será enviada.
			oWsdl:nTimeout          := 180

			oWsdl:SetAuthentication( cUser, cPass )

			lOk := oWsdl:GetAuthentication( cUser, cPass )
			if !lOk
				MsgStop( oWsdl:cError , "SetAuthentication ERROR" )
				fCloseFun( cAliasQry )	
				Return
			endif

			// Faz o parse de uma URL
			xRet := oWsdl:ParseFile( "\" + funName() + ".wsdl" )
			If !xRet
				fMsgConOut( "Erro: " + oWsdl:cError )
				fCloseFun( cAliasQry )
				Return
			EndIf

			aOps := oWsdl:ListOperations()
			If Len( aOps ) == 0
				fMsgConOut( "Erro: " + oWsdl:cError )
				fCloseFun( cAliasQry )
				Return
			EndIf

			// Define a operação
			xRet := oWsdl:SetOperation( aOps[3][1] ) // "CriaFornecedor"
			If !xRet 
				fMsgConOut( "Erro: " + oWsdl:cError )
				fCloseFun( cAliasQry )
				Return
			EndIf

			aComplex := oWsdl:NextComplex()
			while ValType( aComplex ) == "A"

				nOccurs := 1

				xRet := oWsdl:SetComplexOccurs( aComplex[1], nOccurs )
				If xRet == .F.
					fMsgConOut( "Erro ao definir elemento " + aComplex[2] + ", ID " + cValToChar( aComplex[1] ) + ", com " + cValToChar( nOccurs ) + " ocorrencias" )
					fCloseFun( cAliasQry )
					Return
				EndIf

				aComplex := oWsdl:NextComplex()
			EndDo

			aSimple := oWsdl:SimpleInput()

			// posiciona fornecedor
			If SA2->(MsSeek(cFilSA2+AllTrim((cAliasQry)->Z7_XCHAVE)))
				If SA2->A2_MSBLQL == "1"
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Atenção, Fornecedor não esta bloqueado, código: " + AllTrim((cAliasQry)->Z7_XCHAVE))
					(cAliasQry)->(dbSkip())
					LOOP
				Endif
			Else
				U_ZF19GENSAP((cAliasQry)->Z7_XCHAVE,"N","Fornecedor excluído: " + AllTrim((cAliasQry)->Z7_XCHAVE),"SA2")
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf
				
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

			nPos := aScan( aSimple, {|aVet| aVet[2] == "codigoFornecedorParceiro" } )
			xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA2->A2_COD) + AllTrim(SA2->A2_LOJA) )	//codigoFornecedorParceiro
			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf

			If !SA2->A2_EST == "EX"
				If !Empty(SA2->A2_CGC)
					nPos := aScan( aSimple, {|aVet| aVet[2] == "CPFCNPJ" } )
					xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA2->A2_CGC) )	//CPFCNPJ
					If !xRet
						U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
						(cAliasQry)->(dbSkip())
						LOOP
					EndIf
				EndIf
			Else
				If !Empty(SA2->A2_NIFEX)
					nPos := aScan( aSimple, {|aVet| aVet[2] == "CPFCNPJ" } )
					xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA2->A2_NIFEX) )	//CPFCNPJ
					If !xRet
						U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
						(cAliasQry)->(dbSkip())
						LOOP
					EndIf
				EndIf
				
			Endif	

			If !Empty(SA2->A2_NOME)
				nPos := aScan( aSimple, {|aVet| aVet[2] == "nome1" } )
				xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(Substr(SA2->A2_NOME, 1, 35)))	//nome1
				If !xRet
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
					(cAliasQry)->(dbSkip())
					LOOP
				EndIf
			EndIf

			If !Empty(SA2->A2_NREDUZ)
				nPos := aScan( aSimple, {|aVet| aVet[2] == "nome2" } )
				xRet := oWsdl:SetValue( aSimple[nPos][1],  AllTrim(Substr(SA2->A2_NREDUZ, 1, 35)))//nome2
				If !xRet
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
					(cAliasQry)->(dbSkip())
					LOOP
				EndIf
			EndIf

			If !Empty(SA2->A2_END)
				nPos := aScan( aSimple, {|aVet| aVet[2] == "endereco" } )
				xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA2->A2_END) )	//endereco
				If !xRet
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
					(cAliasQry)->(dbSkip())
					LOOP
				EndIf
			EndIf

			if !empty( SA2->A2_NR_END )
				nPos := aScan( aSimple, {|aVet| aVet[2] == "numero" } )
				xRet := oWsdl:SetValue( aSimple[nPos][1], SA2->A2_NR_END )//numero
				If !xRet
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
					(cAliasQry)->(dbSkip())
					LOOP
				EndIf
			EndIf

			If !Empty(SA2->A2_BAIRRO)
				nPos := aScan( aSimple, {|aVet| aVet[2] == "bairro" } )
				xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA2->A2_BAIRRO) )	//bairro
				If !xRet
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
					(cAliasQry)->(dbSkip())
					LOOP
				EndIf
			EndIf

			If !Empty(SA2->A2_CEP)
				nPos := aScan( aSimple, {|aVet| aVet[2] == "CEP" } )
				xRet := oWsdl:SetValue( aSimple[nPos][1], TRANSFORM( SA2->A2_CEP , PesqPict( 'SA2' , 'A2_CEP' ) ) )	//CEP
				If !xRet
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
					(cAliasQry)->(dbSkip())
					LOOP
				EndIf
			EndIf

			If !Empty(SA2->A2_MUN)
				nPos := aScan( aSimple, {|aVet| aVet[2] == "cidade" } )
				xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA2->A2_MUN) )	//cidade
				If !xRet
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
					(cAliasQry)->(dbSkip())
					LOOP
				EndIf
			EndIf

			If !Empty(SA2->A2_EST)
				nPos := aScan( aSimple, {|aVet| aVet[2] == "regiao" } )
				xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA2->A2_EST) )	//regiao
				If !xRet
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
					(cAliasQry)->(dbSkip())
					LOOP
				EndIf
			EndIf

			If !Empty(SA2->A2_TEL)
				nPos := aScan( aSimple, {|aVet| aVet[2] == "telefoneFixo" } )
				xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA2->A2_DDD) + AllTrim(SA2->A2_TEL) )	//telefoneFixo
				If !xRet
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
					(cAliasQry)->(dbSkip())
					LOOP
				EndIf
			EndIf

			If !Empty(SA2->A2_FAX)
				nPos := aScan( aSimple, {|aVet| aVet[2] == "telefoneCelular" } )
				xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA2->A2_DDD) + AllTrim(SA2->A2_FAX) )	//telefoneCelular
				If !xRet
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
					(cAliasQry)->(dbSkip())
					LOOP
				EndIf
			EndIf

			If !Empty(SA2->A2_EMAIL)
				nPos := aScan( aSimple, {|aVet| aVet[2] == "email" } )
				xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA2->A2_EMAIL) )	//email
				If !xRet
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
					(cAliasQry)->(dbSkip())
					LOOP
				EndIf
			EndIf

			nPos := aScan( aSimple, {|aVet| aVet[2] == "marcacaoFornecedorPessoaFisica" } )

			if !empty( SA2->A2_TIPO ) .AND. SA2->A2_TIPO == "F"
				xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim( SA2->A2_TIPO ) )	//marcacaoFornecedorPessoaFisica
			else
				xRet := oWsdl:SetValue( aSimple[nPos][1], "*" )	//marcacaoFornecedorPessoaFisica
			endif

			If !xRet
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf

			If !Empty(SA2->A2_INSCR)
				nPos := aScan( aSimple, {|aVet| aVet[2] == "inscricaoEstadual" } )

				if SA2->A2_TIPO == "F"
					xRet := oWsdl:SetValue( aSimple[nPos][1], "ISENTO" )	//inscricaoEstadual
				else
					xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA2->A2_INSCR) )	//inscricaoEstadual
				endif

				If !xRet
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
					(cAliasQry)->(dbSkip())
					LOOP
				EndIf
			EndIf

			If !Empty(SA2->A2_INSCRM)
				nPos := aScan( aSimple, {|aVet| aVet[2] == "inscricaoMunicipal" } )
				if SA2->A2_TIPO == "F"
					xRet := oWsdl:SetValue( aSimple[nPos][1], "ISENTO" )	//inscricaoMunicipal
				else
					xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(SA2->A2_INSCRM) )	//inscricaoMunicipal
				endif
				If !xRet
					U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro no campo: " + aSimple[nPos][2] + "Erro: " + oWsdl:cError)
					(cAliasQry)->(dbSkip())
					LOOP
				EndIf
			EndIf

			If lMsgfMsgConOut
				// Exibe a mensagem que será enviada
				cMsgSoap := ""
				cMsgSoap := oWsdl:GetSoapMsg()

				memoWrite( "\cMsgSoap.txt", cMsgSoap )
			EndIf

			fMsgConOut( cMsgSoap )

			cMsgSoap	:= strTran( cMsgSoap , '<marcacaoFornecedorPessoaFisica>*</marcacaoFornecedorPessoaFisica>' , '<marcacaoFornecedorPessoaFisica/>' )
			cMsgSoap	:= fwNoAccent( cMsgSoap )
			cMsgSoap	:= encodeUtf8( cMsgSoap )

			// Envia a mensagem SOAP ao servidor
			xRet := oWsdl:SendSoapMsg( cMsgSoap /*cMsg*/)
			if !xRet 
				fMsgConOut( "Erro: " + oWsdl:cError )
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Erro: " + oWsdl:cError,cMsgSoap)
			else
				If lMsgfMsgConOut
					// Recupera os elementos de retorno, já parseados
					cResp := ""
					cResp := oWsdl:GetParsedResponse()
					memoWrite( "\response.txt", cResp )
				EndIf
				U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"A",cResp,cMsgSoap)
			endif
		Else
			U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Conxao Erro: " +AllTrim( str( nStatuHttp )) + " -- " + AllTrim( cHttpError )  ,cMsgSoap)
		endif
		(cAliasQry)->(dbSkip())
	EndDo
	
	IF lIsBlind .AND. !lIsSAPJob
		fMsgConOut("Conexão finalizada com sucesso : CMVSAP01 " + DTOC(dDATABASE) + " - " + TIME() )
		RpcClearEnv()
	Endif

	(cAliasQry)->(DBCloseArea())
Return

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

/*/{Protheus.doc} xCMVSA01
chamada via job por arquivo .INI
@type function
@version 1.00 
@author desconhecido
@since 00/00/0000
@param xParam1, character, Grupo de Empresa
@param xParam2, character, Filial
@param xParam3, character, Recno para Reprocessamento (0 para processar todos os registros pendentes e com erro dos últimos n dias, conforme configuração)
/*/
User Function xCMVSA01(xParam1 as character, xParam2 as character, xParam3 as character)

	Default xParam1 := '01'
	Default xParam2 := '2010022001'
	Default xParam3 := '1023159'

	U_CMVSAP01({{xParam1,xParam2,Val(xParam3)}})

Return()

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
