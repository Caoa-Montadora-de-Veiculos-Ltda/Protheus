#Include "Protheus.ch"
#Include "RestFul.ch"
#Include "topconn.ch"
#Include "tbiconn.ch"
#Include "fileio.ch"

#Define CRLF chr(13) + chr(10)

/*/{Protheus.doc} ZWSR006
   Serviço de integração  para integração clientes, fornecedores e transportadoras com execauto
   @type  Static Function
   @author A.Carlos
   @since 08/12/2021
   @version version
   @param param_name, param_type, param_descr
   @return return_var, return_type, return_description
   @example
   (examples)
   @see (links_or_references)
/*/
User Function ZWSR006( cCodigo , cLoja )  //_xTipo C/F o código pode ser Cliente/Fornecedor

Local cQuery         := ""
Local cAlsQry        := GetNextAlias()
Local _aEmpWis       := {}
Local _nX            := 0
Local FlagLoc        := .F.
Local aResRg         := { .F. } 
Local _cFilFRocha    := AllTrim(SuperGetMV("CMP_FIL301",,"2010033001"))
Local _lJob          := /*TESTE DE CARGA GAP331*/ .T. //IsBlind()

Private oJsEnt       := JsonObject():New()
Private oJsonEnv     := JsonObject():New()
Private cObservacao  := ""

Default cCodigo      := ""
Default cLoja        := ""

Conout("ZWSR006 - Integraçao de envio de entidades para RGLOG - Inicio " + DtoC(date()) + " " + Time() )

//If ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) //Empresa 02-Franco da Rocha
If ( AllTrim(FWCodFil()) $ _cFilFRocha ) //FRANCO DA ROCHA GAP474

   AADD(_aEmpWis, "1002" )
   AADD(_aEmpWis, "1006" )
   AADD(_aEmpWis, "1008" )

EndIf

cQuery := "SELECT "															      + CRLF
cQuery += "    SA1.A1_CGC      AS cCGC, "										+ CRLF
cQuery += "    SA1.A1_COD      AS cCod, "										+ CRLF
cQuery += "    SA1.A1_LOJA     AS cLoja, "									+ CRLF
cQuery += "    SA1.A1_NOME     AS cNome, "									+ CRLF
cQuery += "    SA1.A1_NREDUZ   AS cFantas, "   								+ CRLF
cQuery += "    SA1.A1_END      AS cEnder, "   								+ CRLF
cQuery += "    SA1.A1_BAIRRO   AS cBai, "	    								+ CRLF
cQuery += "    SA1.A1_MUN      AS cMun, "	    								+ CRLF
cQuery += "    SA1.A1_EST      AS cEst, "	    								+ CRLF
cQuery += "    SA1.A1_TEL      AS cTel, "	    								+ CRLF
cQuery += "    SA1.A1_CEP      AS cCep, "	    								+ CRLF
cQuery += "    SA1.A1_CODPAIS  AS cdPais, "	    							+ CRLF
cQuery += "    SA1.A1_INSCR    AS cInsc, "									+ CRLF
cQuery += "    SA1.A1_NREDUZ   AS cNRedz, "									+ CRLF
cQuery += "    SA1.R_E_C_N_O_  AS cRecno, "									+ CRLF
cQuery += "    SA1.A1_COD_MUN  AS cCodMun, "                         + CRLF
cQuery += "    SA1.A1_MSBLQL   AS MSBLQL "                           + CRLF
cQuery += "FROM "	+ retSQLName("SA1") + " SA1 "					         + CRLF
cQuery += "WHERE SA1.A1_FILIAL = '" + xFilial("SA1") + "' " 	      + CRLF
cQuery += "    AND	SA1.A1_XINTEG = 'S' "	       	               + CRLF // GAP331 - So enviara clientes com o campo A1_XINTEG preenchidos com 'S'
cQuery += "    AND	SA1.D_E_L_E_T_ = ' ' "						      	+ CRLF
If !Empty(cCodigo)
   cQuery += "    AND	SA1.A1_COD = '"  + alltrim(cCodigo )  + "' " + CRLF
   cQuery += "    AND	SA1.A1_LOJA = '"  + alltrim(cLoja )  + "' "  + CRLF
EndIf

If Select(cAlsQry) > 0

   (cAlsQry)->(dbCloseArea())

EndIf

// Executa a consulta.
DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAlsQry, .T., .T. )

dbSelectArea(cAlsQry)
(cAlsQry)->(dbGoTop())

If (cAlsQry)->(!EOF())

   While (cAlsQry)->( !Eof() )

      For _nX := 1 to Len(_aEmpWis)

         oJsEnt := JsonObject():New()
         oJsEnt['cd_empresa']          := _aEmpWis[_nX]
         oJsEnt['cd_cliente']          := Alltrim( (cAlsQry)->cCod) + Alltrim( (cAlsQry)->cLoja)  // "92"       //Fixo pelo exemplo RgLog
         oJsEnt['ds_cliente']          := Upper( FwNoAccent( ALLTRIM( U_ZGENESPC( (cAlsQry)->cNome ) ) ) ) //FwNoAccent(Upper(Alltrim( (cAlsQry)->cNome))) //
         oJsEnt['id_filial_cliente']   := "S"       //(cAlsQry)->cLoja   Fixo pelo exemplo RgLog
         oJsEnt['cd_rota']             := "2"       //Fixo pelo exemplo RgLog
         oJsEnt['ds_trato']            := ""
         oJsEnt['ds_nombre']           := ""
         oJsEnt['ds_apellido']         := Upper( FwNoAccent( ALLTRIM( U_ZGENESPC( (cAlsQry)->cFantas ) ) ) ) //FwNoAccent(Upper(Alltrim((cAlsQry)->cFantas)))
         oJsEnt['ds_rubro']            := ""
         oJsEnt['cd_cargo']            := ""
         oJsEnt['ds_cargo']            := ""
         oJsEnt['ds_direccion']        := ""
         oJsEnt['cd_postal']           := ""       //Fixo pelo exemplo RgLog
         oJsEnt['ds_bairro']           := Upper( FwNoAccent( ALLTRIM( U_ZGENESPC( (cAlsQry)->cBai ) ) ) ) //FwNoAccent(Upper(Alltrim((cAlsQry)->cBai)))
         oJsEnt['ds_localidad']        := Alltrim((cAlsQry)->cEst)
         oJsEnt['ds_ddd']              := "11"             //tem que existir
         oJsEnt['ds_telefono']         := "35097700"       //tem que existir
         oJsEnt['ds_fax']              := ""
         oJsEnt['cd_cgc_cliente']      := Alltrim((cAlsQry)->cCGC) // tirar espacos em branco para PF
         oJsEnt['nu_inscricao']        := Alltrim((cAlsQry)->cInsc)
         oJsEnt['cd_situacao']         := IiF( (cAlsQry)->MSBLQL == "1", "16" , "15" )
         oJsEnt['dt_situacao']         := ""
         oJsEnt['cd_uf']               := (cAlsQry)->cEst
         oJsEnt['cd_municipio']        := AllTrim(U_zGENIBGEUF(AllTrim((cAlsQry)->cEst))+(cAlsQry)->cCodMun)       //08 CARACTERES buscar tabela de municipios IBGE   35001 SP
         oJsEnt['nu_prior_carga']      := ""
         oJsEnt['dt_addrow']           := ""               //dToC(date()) + Time()
         oJsEnt['nu_interface']        := ""
         oJsEnt['dt_procesado']        := ""               //dToC(date()) + Time()
         oJsEnt['cd_registro']         := ""
         oJsEnt['id_procesado']        := ""
            
         //If ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) //Empresa 02-Franco da Rocha
         If ( AllTrim(FWCodFil()) $ _cFilFRocha ) //FRANCO DA ROCHA GAP474

	         oJsEnt['cd_deposito'         ] := IiF( _aEmpWis[_nX] == "1002" ,"PREP" ,"RGLOG" )
            /*
            ElseIf ( AllTrim(FwCodEmp()) == "9010" .And. AllTrim(FwFilial()) == "HAD1" ) //90- HMB

               oJsEnt['cd_deposito'         ] := "RGLOG"
            */
         EndIf

         oJsEnt['cd_cliente_erp'] 	:= Alltrim((cAlsQry)->cCGC) // tirar espacos em branco para PF // Alterado: ZWSR007 busca CNPJ nesta TAG -> Alltrim((cAlsQry)->cCod)+Alltrim((cAlsQry)->cLoja)
         oJsEnt['nm_municipio'] 	  	:= Upper( FwNoAccent( ALLTRIM( U_ZGENESPC( (cAlsQry)->cMun ) ) ) ) //FwNoAccent(Upper(Alltrim((cAlsQry)->cMun)))
        
         If _lJob

            aResRg := zPostRg(oJsEnt)

         Else

            FWMsgRun(, {|| aResRg := zPostRg(oJsEnt) }, "Envio de entidades", "Por favor aguarde...")

         EndIf

         FlagLoc := .F.  //--Reinicializa variavel
        
         If aResRg[1]

            SA1->(DbGoTo((cAlsQry)->cRecno))
              
            While !FlagLoc

               FlagLoc := RecLock("SA1",.F.) 

               If FlagLoc

                  SA1->A1_XINTEG := "X"   //-- X = Integrado RgLog
                  SA1->( MsUnLock() )

               ELSE

                  SLEEP(10000)

               EndIf

            EndDo

            /* Caso for enviar uma carga de produtos pelo configurador, comentar mensagens para executar sem parar - COMENTAR DAQUI */
            If !_lJob

               ApMsgInfo("Cliente integrado a RgLog com Sucesso")

            EndIf
            // Comentar até aqui

         Else

            If !_lJob
            
               ApMsgInfo(aResRg[2]) // Caso for enviar uma carga de produtos pelo configurador, comentar mensagens para executar sem parar
		      
            EndIf
            
            cObservacao := Alltrim((cAlsQry)->cCGC) + "-" + _aEmpWis[_nX]
            NotificaFalha(aResRg[2])   // Envio de carga para RGLOG - Caso for enviar uma carga de produtos pelo configurador, comentar mensagens para executar sem parar   

         EndIf

      Next _nX

    	(cAlsQry)->(DbSkip())

	EndDo

EndIf

Conout("ZWSR006 - Integraçao de envio de entidades para RGLOG - Final "+DtoC(date())+" "+Time())

Return aResRg[1]

/*/{Protheus.doc} zPostRg
   Realiza a ação POST na API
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
Static Function zPostRg(oJsEnt)

Local cUrl      := /*TESTE DE CARGA GAP331*/ "wms.rglog.com.br/" //Alltrim(Getmv("CMV_WSR011"))  //"wmshomolog.rglog.com.br/" //
Local cUsua     := Alltrim(Getmv("CMV_WSR009")) // Usuário
Local cSenha    := /*TESTE DE CARGA GAP331*/ "CAgka2694X*" //Alltrim(Getmv("CMV_WSR010")) // Senha encodada no Postman com o tipo Basic
Local cPathUrC  := Alltrim(Getmv("CMV_WSR012")) //"cliente" //
Local aHeader   := {"Content-Type: application/json; charset=utf-8"} //"Content-Type: application/json" 
Local cRes      := Nil
Local cHeaderGet:= ""  
Local oJsRet    := JsonObject():New()
Local cEntidade := ""
Local nCont		 := 0

Private _cErrPost := ""

cUrl := cUrl+cPathUrC
cEntidade := "cliente"

oJsonEnv:=JsonObject():New()
oJsonEnv["usuario"] := cUsua    // Usuário
oJsonEnv["senha"]   := cSenha   // Senha encodada no Postman com o tipo Basic
oJsonEnv[cEntidade] := oJsEnt

//oRest:SetPostParams( FWJsonSerialize(oJson) )
//oRest:nTimeOut := 10
_cErrPost:=oJsonEnv:toJson()

While Valtype(cRes) == "U"

   nCont++
   cRes := HttpPost( cUrl, "", oJsonEnv:toJson(), 60, aheader, @cHeaderGet)

   If nCont == 10 //10 tentativas de conexão com o host

      Exit

   EndIf 

EndDo

cRes := DecodeUTF8(cRes) // GAP331 - Adicionado para evitar problemas com o retorno da API da RG Log

if Valtype(cRes) == "U"

   Return { .F. , "Não existe retorno do Host, excedido o numero de tentativas de conexão" }
   
EndIf

oJsRet:FromJSON(cRes)

if oJsRet:hasProperty("status") = .F.

   Return { .F. , "Não retornou Status de Processamento:" + cRes }

EndIf

if oJsRet["status"] == 201 

   Return { .T. , "Ok, processado" + cRes }
   
EndIf

if oJsRet["status"] >= 500 .AND. oJsRet["status"] < 600 

   Return { .F. , "Erro interno do servidor RgLog" + cRes }
   
EndIf

if oJsRet["status"] >= 400 .AND. oJsRet["status"] < 500 

   Return { .F. , "Erro no corpo" + cRes }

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

Local aMailDest      := /*TESTE DE CARGA GAP331*/ "victor.gmatos@caoa.com.br"// StrTokArr( Alltrim(Getmv("CMV_WSR013")),  ";" )
Local cMailDestino   := aMailDest[1]
Local cMailCopia     := ""
Local cAssunto	      := "Falha no envio do arquivo de integração de Cliente com RGLog"
Local cHtml          := ""
Local aAttach        := ""
Local lMsgErro       := .F.
Local lMsgOK         := .F.
Local cReplyTo	      := ""
Local cRotina        := "ZWSR006"
Local cAmbiente	   := Alltrim(GetEnvServer()) // GAP331 - Adicionado para melhorar a identificacao no e-mail

// GAP331 - Irá buscar se já enviou e-mail com o mesmo erro no mesmo dia
Local cAliasSZU      := GetNextAlias() // GAP331 - Irá buscar se já enviou e-mail com o mesmo erro no mesmo dia
Local cData          := DtoS(Date())

Aeval(aMailDest, {|cIt| cMailCopia += cIT + ";"}, 2, Len(aMailDest))

cHtml := "<h2>" 
cHtml += "  Olá " + cMailCopia + "                                                              <br/>" 
cHtml += "  Houve uma falha no envio do cadastro de Cliente na integração com a RG Log.         <br/>" 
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
	"cliente": {
		"cd_empresa": "1002",
		"cd_cliente": "00212501",
		"ds_cliente": "JACKSON OLIVEIRA DE ARAUJO",
		"id_filial_cliente": "S",
		"cd_rota": "2",
		"ds_trato": "",
		"ds_nombre": "",
		"ds_apellido": "VMS FEIRA DE SANTANA",
		"ds_rubro": "",
		"cd_cargo": "",
		"ds_cargo": "",
		"ds_direccion": "",
		"cd_postal": "",
		"ds_bairro": "CENTRO  BRAVO",
		"ds_localidad": "BA",
		"ds_ddd": "11",
		"ds_telefono": "35097700",
		"ds_fax": "",
		"cd_cgc_cliente": "60614480582",
		"nu_inscricao": "",
		"cd_situacao": "15",
		"dt_situacao": "",
		"cd_uf": "BA",
		"cd_municipio": "2930402",
		"nu_prior_carga": "",
		"dt_addrow": "",
		"nu_interface": "",
		"dt_procesado": "",
		"cd_registro": "",
		"id_procesado": "",
		"cd_deposito": "PREP",
		"cd_cliente_erp": "60614480582",
		"nm_municipio": "SERRA PRETA"
	}
}

*/
