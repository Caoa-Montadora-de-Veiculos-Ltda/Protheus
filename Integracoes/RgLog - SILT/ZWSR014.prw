#Include "TOTVS.CH"
#Include "RESTFUL.CH"

Static _aMsgRet := {}

/*
===================================================================================================
Programa.:              ZWSR014
Autor....:              CAOA - Evandro Mariano
Data.....:              30/10/2023
Descricao / Objetivo:   Rotina responsavel por enviar os fornecedores para a RgLog
Historico: 				
====================================================================================================
*/
User Function ZWSR014( _cCodigo , _cLoja )

Local _cQrySA2      := ""
Local _cAlsSA2      := GetNextAlias()
Local _aEmpWis      := {}
Local _nX           := 0
Local _lJob         := IsBlind() //GAP331 - CHUMBAR .T. PARA NÃO TRAVAR NA CARGA DE CADASTRO
Local _aRetJson     := { .F. } 
Local _cFilFRocha 	:= AllTrim(SuperGetMV("CMP_FIL301",,"2010033001"))

Private oJson       := JsonObject():New()
Private oJsonEnv    := JsonObject():New()
Private cObservacao := ""

Default _cCodigo    := ""
Default _cLoja      := ""

DbSelectArea("SA2")

If _lJob

    Conout("ZWSR014 - Integraçao de envio do fornecedor para RGLOG - Inicio: " + DtoC(date()) + " " + Time() )

EndIf

//If ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) //Empresa 02-Franco da Rocha
If ( AllTrim(FWCodFil()) $ _cFilFRocha ) //FRANCO DA ROCHA GAP474

    AADD(_aEmpWis, "1002" )
    AADD(_aEmpWis, "1006" )
    AADD(_aEmpWis, "1008" )

EndIf
    
_aMsgRet := {}

If Select( (_cAlsSA2) ) > 0

    (_cAlsSA2)->(DbCloseArea())

EndIf

_cQrySA2 := "SELECT "                                                       + CRLF 
_cQrySA2 += "    SA2.A2_CGC, "                                              + CRLF 
_cQrySA2 += "    SA2.A2_COD, "                                              + CRLF 
_cQrySA2 += "    SA2.A2_LOJA, "                                             + CRLF 
_cQrySA2 += "    SA2.A2_NOME, "                                             + CRLF 
_cQrySA2 += "    SA2.A2_NREDUZ, "                                           + CRLF 
_cQrySA2 += "    SA2.A2_END, "                                              + CRLF 
_cQrySA2 += "    SA2.A2_BAIRRO, "                                           + CRLF 
_cQrySA2 += "    SA2.A2_MUN, "                                              + CRLF 
_cQrySA2 += "    SA2.A2_EST, "                                              + CRLF 
_cQrySA2 += "    SA2.A2_TEL, "                                              + CRLF 
_cQrySA2 += "    SA2.A2_CEP, "                                              + CRLF 
_cQrySA2 += "    SA2.A2_CODPAIS, "                                          + CRLF 
_cQrySA2 += "    SA2.A2_INSCR, "                                            + CRLF
_cQrySA2 += "    SA2.A2_NREDUZ, "                                           + CRLF 
_cQrySA2 += "    SA2.A2_TIPO, "                                             + CRLF 
_cQrySA2 += "    SA2.A2_COD_MUN, "                                          + CRLF 
_cQrySA2 += "    SA2.A2_MSBLQL, "                                           + CRLF 
_cQrySA2 += "    SA2.A2_XINTEG, "                                           + CRLF 
_cQrySA2 += "    SA2.R_E_C_N_O_  AS RECSA2 "                                + CRLF
_cQrySA2 += "FROM " + RetSQLName("SA2") + " SA2 "                           + CRLF
_cQrySA2 += "WHERE SA2.A2_FILIAL = '" + FwXFilial("SA2") + "' "             + CRLF
If !Empty(_cCodigo)                                             
    _cQrySA2 += "    AND	SA2.A2_COD = '"  + AllTrim(_cCodigo ) + "' "    + CRLF
    _cQrySA2 += "    AND	SA2.A2_LOJA = '"  + AllTrim(_cLoja ) + "' "     + CRLF
EndIf       
_cQrySA2 += "    AND SA2.A2_XINTEG = 'S' "                                  + CRLF // GAP331 - So enviara fornecedores com o campo A2_XINTEG preenchidos com 'S'
_cQrySA2 += "    AND SA2.D_E_L_E_T_ = ' ' "                                 + CRLF
_cQrySA2 += "ORDER BY SA2.A2_COD, SA2.A2_LOJA "                             + CRLF

DbUseArea( .T., "TOPCONN", TcGenQry(,,_cQrySA2), _cAlsSA2, .T., .T. )

DbSelectArea(_cAlsSA2)
(_cAlsSA2)->(dbGoTop())

If (_cAlsSA2)->( !Eof() )

    While (_cAlsSA2)->( !Eof() )

        If !( (_cAlsSA2)->A2_XINTEG == 'N') //Só realiza a integração para fornecedores permitidos.

            For _nX := 1 to Len(_aEmpWis)

                oJson := JsonObject():New()
                oJson['cd_empresa'          ] := _aEmpWis[_nX]
                oJson['cd_fornecedor'       ] := "9" + AllTrim( (_cAlsSA2)->A2_COD ) + AllTrim( (_cAlsSA2)->A2_LOJA )
                oJson['cd_uf'               ] := (_cAlsSA2)->A2_EST
                oJson['cd_municipio'        ] := AllTrim( U_zGENIBGEUF( AllTrim((_cAlsSA2)->A2_EST) ) + (_cAlsSA2)->A2_COD_MUN )
                oJson['ds_municipio'        ] := Upper( FwNoAccent( ALLTRIM( U_ZGENESPC( (_cAlsSA2)->A2_MUN ) ) ) ) //AllTrim( (_cAlsSA2)->A2_MUN )
                oJson['nm_municipio'        ] := Upper( FwNoAccent( ALLTRIM( U_ZGENESPC( (_cAlsSA2)->A2_MUN ) ) ) ) //AllTrim( (_cAlsSA2)->A2_MUN )
                oJson['cd_cgc_fornecedor'   ] := IiF( AllTrim( (_cAlsSA2)->A2_TIPO ) == 'X', "9" + AllTrim( (_cAlsSA2)->A2_COD ) + AllTrim( (_cAlsSA2)->A2_LOJA ), AllTrim((_cAlsSA2)->A2_CGC) )
                oJson['ds_razao_social'     ] := Upper( FwNoAccent( ALLTRIM( U_ZGENESPC( (_cAlsSA2)->A2_NOME ) ) ) ) //AllTrim( (_cAlsSA2)->A2_NOME )
                oJson['ds_endereco'         ] := Upper( FwNoAccent( ALLTRIM( U_ZGENESPC( (_cAlsSA2)->A2_END ) ) ) ) //AllTrim( (_cAlsSA2)->A2_END )
                oJson['ds_bairro'           ] := Upper( FwNoAccent( ALLTRIM( U_ZGENESPC( (_cAlsSA2)->A2_BAIRRO ) ) ) ) //AllTrim( (_cAlsSA2)->A2_BAIRRO )
                oJson['nu_telefone'         ] := ""
                oJson['nm_gerente'          ] := ""         //Buscar no cadastro de gerentes
                oJson['nu_inscricao'        ] := AllTrim( (_cAlsSA2)->A2_INSCR )
                oJson['fg_devolucao'        ] := ""
                oJson['cd_situacao'         ] := IiF( (_cAlsSA2)->A2_MSBLQL == "1", "16" , "15" )
                oJson['dt_situacao'         ] := ""
                oJson['cd_postal'           ] := ""
                oJson['cd_pais'             ] := ""
                oJson['cd_empresa_sap'      ] := ""
                oJson['nm_fantasia'         ] := Upper( FwNoAccent( ALLTRIM( U_ZGENESPC( (_cAlsSA2)->A2_NREDUZ ) ) ) ) //AllTrim( (_cAlsSA2)->A2_NREDUZ )
                oJson['cd_cep'              ] := AllTrim( (_cAlsSA2)->A2_CEP )
                oJson['nu_fax'              ] := ""
                oJson['nu_telefone2'        ] := ""
                oJson['tp_fornecedor'       ] := ""
                oJson['dt_addrow'           ] := DtoC( dDataBase )+' '+Time()
                oJson['nu_interface'        ] := ""
                oJson['dt_procesado'        ] := ""
                oJson['cd_registro'         ] := ""
                oJson['id_procesado'        ] := "N"
                    
                //If ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) //Empresa 02-Franco da Rocha
                If ( AllTrim(FWCodFil()) $ _cFilFRocha ) //FRANCO DA ROCHA GAP474

	                oJson['cd_deposito'         ] := IiF( _aEmpWis[_nX] == "1002" ,"PREP" ,"RGLOG" )
                    //ElseIf ( AllTrim(FwCodEmp()) == "9010" .And. AllTrim(FwFilial()) == "HAD1" ) //90- HMB
                    //    oJson['cd_deposito'         ] := "RGLOG"

                EndIf
                    
                oJson['cd_fornecedor_erp'   ] := "9" + AllTrim( (_cAlsSA2)->A2_COD ) + AllTrim( (_cAlsSA2)->A2_LOJA )
                oJson['id_nacional'         ] := ""
                oJson['cd_placa'            ] := ""
                oJson['cd_tipo_veiculo'     ] := ""
                oJson['id_proprio'          ] := ""

                If _lJob

                    _aRetJson := zEnviaJson(oJson)

                Else

                    FWMsgRun(, {|| _aRetJson := zEnviaJson(oJson) }, "Envio do fornecedor", "Enviando, aguarde por favor...")

                EndIf

                If _aRetJson[1]
            
                    SA2->(DbGoTo((_cAlsSA2)->RECSA2))

                    RecLock("SA2",.F.) 
                    SA2->A2_XINTEG := "X"   //-- X = Integrado RgLog
                    SA2->( MsUnLock() )

                Else
                        
                    If _lJob

                        Conout("ZWSR014 - Erro no envio do fornecedor retorno do Json: " + Alltrim(_aRetJson[2]) +" - "+DtoC(date())+" "+Time())

                    Else

                        MsgInfo("Erro no envio do fornecedor retorno do Json: " + Alltrim(_aRetJson[2]), "ZWSR014")

                    EndIf

                    cObservacao := Alltrim((_cAlsSA2)->A2_CGC) + "-" + _aEmpWis[_nX]
                    NotificaFalha(_aRetJson[2])   // GAP331 - Envio de carga para RGLOG - Caso for enviar uma carga de produtos pelo configurador, comentar mensagens para executar sem parar

                EndIf
                    
            Next _nX

        Else

            If _lJob

                Conout("ZWSR014 - Fornecedor está cadastrado para não enviar integração para a RgLog - "+DtoC(date())+" "+Time())

            Else

                MsgInfo("Fornecedor está cadastrado para não enviar integração para a RgLog", "ZWSR014")

            EndIf

        EndIf

        (_cAlsSA2)->(DbSkip())

    EndDo

    (_cAlsSA2)->(DbCloseArea())
    
Else

    If _lJob

        Conout("ZWSR014 - Não localizado fornecedor para envio - "+DtoC(date())+" "+Time())

    Else

        MsgInfo("Não localizado fornecedor para envio", "ZWSR014")

    EndIf

EndIf

If _lJob

    Conout("ZWSR014 - Integraçao de envio do fornecedor para RGLOG - Termino: "+DtoC(date())+" "+Time())

EndIf

Return(_aRetJson[1])

/*
===================================================================================================
Programa.:              ZWSR014
Autor....:              CAOA - Evandro Mariano
Data.....:              30/10/2023
Descricao / Objetivo:   Rotina responsavel por enviar os fornecedores para a RgLog
Historico: 				
====================================================================================================
*/
Static Function zEnviaJson(oJson)

Local _cUrl         := /*TESTE DE CARGA GAP331*/ "wms.rglog.com.br/fornecedor" //Alltrim(Getmv("CMV_WSR011")) + Alltrim(Getmv("CMV_WSR008")) // "wmshomolog.rglog.com.br/fornecedor" //
Local _cUsuario     := Alltrim(Getmv("CMV_WSR009")) // Usuário
Local _cSenha       := /*TESTE DE CARGA GAP331*/ "CAgka2694X*" //Alltrim(Getmv("CMV_WSR010")) // Senha encodada no Postman com o tipo Basic
Local _cEntidade    := "fornecedor"
Local _aHeader      := {"Content-Type: application/json; charset=utf-8"} //"Content-Type: application/json" 
Local _cHeaderGet   := ""  
Local _cRetRest     := Nil
Local _nCont		:= 0
Local oJsRet        := JsonObject():New()

oJsonEnv:=JsonObject():New()

oJsonEnv["usuario"  ] := _cUsuario
oJsonEnv["senha"    ] := _cSenha
oJsonEnv[_cEntidade ] := oJson

While Valtype(_cRetRest) == "U"

    _nCont++
    _cRetRest := HttpPost( _cUrl, "", oJsonEnv:toJson(), 60, _aHeader, @_cHeaderGet)

    If _nCont == 10
        
        Exit
    
    EndIf 

EndDo

_cRetRest := DecodeUTF8(_cRetRest) // GAP331 - Adicionado para evitar problemas com o retorno da API da RG Log

If Valtype(_cRetRest) == "U"

    Return { .F. , "Não existe retorno do Host, excedido o numero de tentativas de conexão"}

EndIf

oJsRet:FromJSON(_cRetRest)

If oJsRet:hasProperty("status") == .F.

    Return { .F. , "Não retornou Status de Processamento:" + _cRetRest}

EndIf

If oJsRet["status"] == 201 

    Return { .T. , "Ok, processado" + _cRetRest}

EndIf

If oJsRet["status"] >= 500 .AND. oJsRet["status"] < 600 

    Return { .F. , "Erro interno do servidor RgLog" + _cRetRest}

EndIf

If oJsRet["status"] >= 400 .AND. oJsRet["status"] < 500 

    Return { .F. , "Erro no corpo" + _cRetRest}

EndIf

Return

/*/{Protheus.doc} NotificaFalha
   Envia o Log de e-mail casa haja erro na execução
   @type  Static Function
   @author A.Carlos
   @since 07/12/2021
   @version version
   @param param_name, param_type, param_descr
   @return return_var, return_type, return_description
   @example
   (examples)
   @see (links_or_references)
/*/
Static Function NotificaFalha(cMsgErr)  	// (cMailDestino	,cMailCopia	,cAssunto	,cHtml		,aAttach	,lMsgErro  ,lMsgOK		,Rotina,	Observação	, cReplyTo	)Local aMailDest     := StrTokArr( Alltrim(Getmv("CMV_WMS024")),  ";" )

Local aMailDest     := StrTokArr( Alltrim(Getmv("CMV_WSR013")),  ";" )
Local cMailDestino  := aMailDest[1]
Local cMailCopia    := ""
Local cAssunto	    := "Falha no envio do arquivo de integração de Fornecedor com RGLog"
Local cHtml         := ""
Local aAttach       := ""
Local lMsgErro      := .F.
Local lMsgOK        := .F.
Local cReplyTo	    := ""
Local cRotina       := "ZWSR014"
Local cAmbiente	    := Alltrim(GetEnvServer()) // GAP331 - Adicionado para melhorar a identificacao no e-mail

// GAP331 - Irá buscar se já enviou e-mail com o mesmo erro no mesmo dia
Local cAliasSZU     := GetNextAlias() // GAP331 - Irá buscar se já enviou e-mail com o mesmo erro no mesmo dia
Local cData         := DtoS(Date())

Aeval(aMailDest, {|cIt| cMailCopia += cIT + ";"}, 2, Len(aMailDest))

cHtml := "<h2>"                                                                       
cHtml += "  Olá " + cMailCopia + "                                                              <br/>" 
cHtml += "  Houve uma falha no envio do cadastro de Fornecedor na integração com a RG Log.      <br/>" 
cHtml += "  Data da execução: " + cData  + " " + time() + "                                     <br/>" 
cHtml += "  Por favor, informe ao setor de T.I.                                                 <br/>" 
cHtml += "<br/>"
cHtml += "  Detalhe do erro:                                                                    <br/>" 
cHtml += "</h2>"                                                                                                                                   
cHtml += "" + cMsgErr + "                                                                       <br/>" 
cHtml += "<h2> Arquivo Enviado: </h2> " 
cHtml += "" + oJsonEnv:tojson() + "                                                             <br/>" 
cHtml += "<h5> Este e-mail foi gerado pela rotina " + cRotina + " no Ambiente " + cAmbiente + " </h5>" // GAP331 - Adicionado para melhorar a identificacao no e-mail

Begin Sequence

    // PROCURA SE JA FOI ENVIADO E-MAIL PARA ESSE ERRO, PARA EVITAR ENVIAR VÁRIOS E-MAILS COM O MESMO ERRO NO MESMO DIA | DDataBase + cRotina + cObservacao
    BeginSql Alias cAliasSZU

        SELECT 
            SZU.R_E_C_N_O_ NREGSZU
        FROM %table:SZU% SZU 
        WHERE SZU.%notDel%
        AND SZU.ZU_FILIAL = %XFilial:SZU%
        AND SZU.ZU_DATA = %Exp:cData%
        AND SZU.ZU_ROTINA = %Exp:cRotina%
        AND SZU.ZU_OBSERV = %Exp:cObservacao%
        AND SZU.%notDel%		  

    EndSql 

    If (cAliasSZU)->(Eof())

        lRes := U_ZGENMAIL( cMailDestino , cMailCopia , cAssunto , cHtml , aAttach , lMsgErro , lMsgOK , cRotina , cObservacao , cReplyTo )

    Else

        Break

    EndIf

End Sequence

Return

/* Exemplo de JSON de envio:

{
	"usuario": "caoa.totvs",
	"senha": "rg_wms_homolog",
	"fornecedor": {
		"cd_empresa": "1006",
		"cd_fornecedor": "900638602",
		"cd_uf": "EX",
		"cd_municipio": "99999",
		"ds_municipio": "EXTERIOR",
		"nm_municipio": "EXTERIOR",
		"cd_cgc_fornecedor": "900638602",
		"ds_razao_social": "MOBITECH CO LTD",
		"ds_endereco": "10 1 UNIT 2 BUILDING 1 53 GANGCHENG X",
		"ds_bairro": "GANGCHENG XILU",
		"nu_telefone": "",
		"nm_gerente": "",
		"nu_inscricao": "",
		"fg_devolucao": "",
		"cd_situacao": "15",
		"dt_situacao": "",
		"cd_postal": "",
		"cd_pais": "",
		"cd_empresa_sap": "",
		"nm_fantasia": "MOBITECH CO LTD",
		"cd_cep": "00000000",
		"nu_fax": "",
		"nu_telefone2": "",
		"tp_fornecedor": "",
		"dt_addrow": "11/05/2026 16:14:10",
		"nu_interface": "",
		"dt_procesado": "",
		"cd_registro": "",
		"id_procesado": "N",
		"cd_deposito": "RGLOG",
		"cd_fornecedor_erp": "900638602",
		"id_nacional": "",
		"cd_placa": "",
		"cd_tipo_veiculo": "",
		"id_proprio": ""
	}
}

*/
