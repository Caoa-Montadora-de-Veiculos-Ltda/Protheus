#Include "Protheus.ch"
#Include "RestFul.ch"
#include "topconn.ch"
#Include "tbiconn.ch"
#include "fileio.ch"
#INCLUDE "FWMVCDEF.CH"
#define CRLF chr(13) + chr(10)

/*/{Protheus.doc} GET
    Retorna saldo de estoque da RG Log e atualiza o estoque do Protheus
@return     
@author         Victor Gisoldi Matos
@since          06/01/2025
@version        1.0
@description:

Json de envio da Caoa:
{
"cd_empresa": "string",
"cd_produto": "string"
}

Retorno Esperado da RG Log:
{
    "cd_empresa": "1",
    "cd_produto": "815215H510",
    "qt_estoque": "0",
    "qt_res_saida": "0",
    "qt_transito_saida": "0",
    "qt_transito_entrada": "0",
}

Obs.: Codigo das empresas Caoa -> 1002 = Chery Anapolis | 1006 = Subaru | 1008 = Hyundai
*/
User Function ZWSR022()

Local cAlias    := GetNextAlias()
Local cQuery    := ""
Local cEmpre    := ""
Local aResRg    := {.F.}

Conout("WSR022 - Integraçao de Saldo em Estoque RGLOG - Inicio " + DtoC(date()) + " " + Time() )

    SB1->( DbSetOrder(1) )

    If Select(cAlias) > 0
		(cAlias)->(dbCloseArea())
	EndIf

    cQuery := " SELECT SB1.B1_COD, SBM.BM_CODMAR "                  + CRLF
    cQuery += " FROM " + RetSqlName("SB1") + " SB1 "                + CRLF
    cQuery +=   " JOIN "+RetSqlName("SBM")+" SBM "                  + CRLF
	cQuery +=       " ON SBM.BM_FILIAL = SB1.B1_FILIAL "            + CRLF
	cQuery +=       " AND SBM.BM_GRUPO = SB1.B1_GRUPO "             + CRLF
	cQuery +=       " AND SBM.D_E_L_E_T_ = ' ' "                    + CRLF
    cQuery += " WHERE SB1.B1_FILIAL = '" + xFilial("SB1") + "' "    + CRLF
    cQuery += " AND	SB1.D_E_L_E_T_ = ' ' "                          + CRLF
    cQuery += " AND	SB1.B1_XINTEG = 'S' "                           + CRLF

    DbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cAlias,.T.,.F.)
	DbSelectArea(cAlias)
	(cAlias)->(dbGoTop())

    While ((cAlias)->(!Eof()))

        cEmpre := ""
        If Alltrim((cAlias)->BM_CODMAR) =="CHE"
            cEmpre  := "1002"
        ElseIf AllTrim((cAlias)->BM_CODMAR) =="SBR"
            cEmpre  := "1006"
        ElseIf AllTrim((cAlias)->BM_CODMAR) =="HYU"
            cEmpre  := "1008"
        EndIf

        oJsReq:=JsonObject():New()
        oJsReq["cd_empresa"] := cEmpre
        oJsReq["cd_produto"] := Alltrim(SUBSTR((cAlias)->B1_COD,1,23))

        aResRg := zPostRg(oJsReq)

    EndDo

Conout("WSR022 - Integraçao de Saldo em Estoque RGLOG - Final " + DtoC(date()) + " " + Time() )

Return

/*/{Protheus.doc} zPostRg
    Envio de Requisicao para RGLOG
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 07/01/2025
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function zPostRg(oJsReq)

Local cUrl      := Alltrim(Getmv(/*"CMV_WSR007"*/)) // a RGLOG ainda nao disponibilizou a URL
Local oJsRet    := JsonObject():New()
Local aHeader   := {"Content-Type: application/json; charset=utf-8"} 
Local cRes      := Nil
Local cHeaderGet:= ""
Local nCont     := 0
Local aPrdEst   := {}

While Valtype(cRes) = "U"

    nCont++
    cRes := HttpPost( cUrl, "", oJsReq:toJson(), 60, aheader, @cHeaderGet)

    If nCont == 10

        Exit

    EndIf

EndDo

if Valtype(cRes) = "U"

    Return {.f., "Não existe retorno do Host, excedido o numero de tentativas de conexão"}

EndIf

oJsRet:FromJSON(cRes)

if oJsRet:hasProperty("status") = .F.

    Return { .F., "Não retornou Status de Processamento:" + cRes}

Endif

if  oJsRet["status"] = 200 

    // FAZ O PROCESSAMENTO APRA ATUALIZAÇÃO DE ESTOQUE

    aPrdEst[1] := { "cd_empresa" , AllTrim(_oJson:GetJsonText("cd_empresa")) }                      // "cd_empresa": "1",
    aPrdEst[2] := { "cd_produto" , AllTrim(_oJson:GetJsonText("cd_produto")) }                      // "cd_produto": "815215H510",
    aPrdEst[3] := { "qt_estoque" , AllTrim(_oJson:GetJsonText("qt_estoque")) }                      // "qt_estoque": "0",
    aPrdEst[4] := { "qt_res_saida" , AllTrim(_oJson:GetJsonText("qt_res_saida")) }                  // "qt_res_saida": "0",
    aPrdEst[5] := { "qt_transito_saida" , AllTrim(_oJson:GetJsonText("qt_transito_saida")) }        // "qt_transito_saida": "0",
    aPrdEst[6] := { "qt_transito_entrada" , AllTrim(_oJson:GetJsonText("qt_transito_entrada")) }    // "qt_transito_entrada": "0",

    If AtuEst(aPrdEst) // Atualiza nosso estoque

        Return { .T., "Ok, processado e estoque atualizado" + cRes}

    Else

        Return { .T., "Ok, Erro na atualização do estoque" + cRes}

    EndIf

ElseIf oJsRet["status"] >= 400 .AND. oJsRet["status"] < 500 

    Return { .F., "Erro no corpo" + cRes}

ElseIf oJsRet["status"] >= 500 .AND. oJsRet["status"] < 600 

    Return { .F., "Erro interno do servidor RgLog" + cRes}

Else 

    Return { .F., "Erro inesperado no retorno do servidor RgLog" + cRes}

EndIF

Return

/*/{Protheus.doc} AtuEst
    Atualiza estoque da Caoa
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 07/01/2025
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function AtuEst(aPrdEst)

Local aArea     := FWGetArea()
Local lRet      := .T.
Local cProduto  := ""
Local cArmazem  := ""
Local nQtdEst   := 0

// Define parametros que sera usado na pesquisa
cProduto := aPrdEst[2][2]
cArmazem := "01"
nQtdEst  := Val( aPrdEst[3][2] )

// Abre a tabela de produtos
DbSelectArea('SB2')
SB2->(DbSetOrder(1)) // B2_FILIAL + B2_COD + B2_LOCAL

// Se conseguir posicionar no produto
IF SB2->(DbSeek(FWxFilial('SB2') + cProduto + cArmazem ))

    RecLock('SB2', .F.)
        SB2->B2_QATU := nQtdEst // Atualiza estoque atual (verificar se esta )
    SB2->(MsUnlock())

Else

    lRet := .F.

EndIf

FWRestArea(aArea)

Return lRet
















/*

Local cQuery     := ""
Local cQrySB1    := ""
Local cAliasTRB  := GetNextAlias() 
Local cAliasTR1  := GetNextAlias()  
Local _cAlsSB1   := GetNextAlias()   
//Local FlagLoc    := .F.
//Local aErrRg     := {}
Local aResRg     := { .F. } 
Local _cArmazem  := 'FDR'
//Local _cGrupo    := ' '
//Local _cMarca    := ' '
Private _cEmpWis := ""
Private _cDepWis := "RGLOG"

Default cCodProd  := "R-025CHA-1506604"
Default _lVisual  := .F.

Static oZPEC08Peca  := DMS_Peca():New()
Static _oSaldoPec	:= SaldoCAOAPEC():New() 

Conout("WSR018 - Integraçao de estoque_saldo de produto para RGLOG - Inicio "+DtoC(date())+" "+Time())

	SB1->( DbSetOrder(1) )

    If Select(_cAlsSB1) > 0
		(_cAlsSB1)->(dbCloseArea())
	EndIf

	cQrySB1 := "SELECT SB1.B1_FILIAL, SB1.B1_COD, SB1.B1_DESC, SB1.B1_GRUPO," + CRLF
	cQrySB1 += " SB1.B1_MSBLQL, SB1.R_E_C_N_O_ RECNO, SBM.BM_CODMAR "         + CRLF 
    cQrySB1 += " FROM "	+ RetSqlName("SB1") + " SB1 "					      + CRLF                                                         
    cQrySB1 += " LEFT JOIN "+RetSqlName("SBM")+" SBM "						  + CRLF
	cQrySB1 += " 		ON SBM.BM_FILIAL = SB1.B1_FILIAL "					  + CRLF
	cQrySB1 += " 		AND SBM.BM_GRUPO = SB1.B1_GRUPO "					  + CRLF
	cQrySB1 += " 		AND SBM.D_E_L_E_T_ = ' ' "                            + CRLF
	cQrySB1 += " WHERE SB1.B1_FILIAL = '" + xFilial("SB1") + "'" 		      + CRLF										
	cQrySB1 += " 	AND	SB1.D_E_L_E_T_ = ' '"						          + CRLF
    //cQrySB1 += " 	AND	SB1.B1_XINTEG = 'S'"	       				          + CRLF

    If !Empty(cCodProd) 
   
        cQrySB1 += " 	AND	SB1.B1_COD   = '" + alltrim(cCodProd) + "'"	+ CRLF
    
    Elseif AllTrim(FwCodEmp()) <> "9010"
        //--Chamada via schedule
        cQrySB1 += "    AND SB1.B1_COD LIKE 'R%' "  + CRLF 
    
    EndIf

	DbUseArea(.T.,"TOPCONN",TcGenQry(,,cQrySB1),_cAlsSB1,.T.,.F.)
	DbSelectArea(_cAlsSB1)
	(_cAlsSB1)->(dbGoTop())

	While ((_cAlsSB1)->( !Eof() ))

        _cEmpWis := ""
		_cDepWis := ""
        If ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) //Empresa 02-Franco da Rocha
            If AllTrim((_cAlsSB1)->BM_CODMAR) =="CHE"
                _cEmpWis := "1002"
			    _cDepWis := "PREP"
            ElseIf AllTrim((_cAlsSB1)->BM_CODMAR) =="SBR"
                _cEmpWis := "1006"
			    _cDepWis := "RGLOG"
            ElseIf AllTrim((_cAlsSB1)->BM_CODMAR) =="HYU"
                _cEmpWis := "1006"
			    _cDepWis := "RGLOG"
            EndIf
        ElseIf( AllTrim(FwCodEmp()) == "9010" .And. AllTrim(FwFilial()) == "HAD1" ) //90- HMB
            If AllTrim((_cAlsSB1)->BM_CODMAR) =="HYU"
                _cEmpWis := "1008"
			    _cDepWis := "RGLOG"
            EndIf
		EndIf

        If Select(cAliasTRB) > 0
            (cAliasTRB)->(dbCloseArea())
        EndIf

        _oSaldoPec:CarregaCAOAPEC((_cAlsSB1)->B1_COD, _cArmazem, (_cAlsSB1)->B1_GRUPO, (_cAlsSB1)->BM_CODMAR, )

        // Executa a consulta.
        DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasTRB, .T., .T. )

        DbSelectArea((cAliasTRB))
        nTotReg := Contar(cAliasTRB,"!Eof()")
        (cAliasTRB)->(dbGoTop())

    //    Procregua(nTotReg)

        If Select(cAliasTR1) > 0
            (cAliasTR1)->(dbCloseArea())
        EndIf

        cQuery := " SELECT * " + CRLF
        cQuery += "     FROM WIS.V_ENDERECO_ESTOQUE_V3@DBLINK_WISPROD ESTWIS      " + CRLF  
        cQuery += "     WHERE RTRIM(LTRIM(ESTWIS.CD_PRODUTO)) = '" + cCodProd +"' " + CRLF  
        cQuery += "     AND ESTWIS.CD_EMPRESA = '" +_cEmpWis + "'" + CRLF

        DbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cAliasTR1,.T.,.F.)
        DbSelectArea(cAliasTR1)
        (cAliasTR1)->(dbGoTop())

        oJsProd:=JsonObject():New()
	    oJsProd["cd_empresa"]           := _cEmpWis
		oJsProd["cd_produto"]           := Alltrim(SUBSTR((_cAlsSB1)->B1_COD,1,23))
        oJsProd["qt_estoque"]           := Alltrim(STR((cAliasTR1)->QT_ESTOQUE))
        oJsProd["qt_res_saida"]         := Alltrim(STR((cAliasTR1)->QT_RES_SAIDA))
        oJsProd["qt_transito_saida"]    := Alltrim(STR((cAliasTR1)->QT_TRANSITO_SAIDA))
        oJsProd["qt_transito_entrada"]  := Alltrim(STR((cAliasTR1)->QT_TRANSITO_ENTRADA))

        If IsBlind()
            aResRg := zPostRg(oJsProd)
        Else
            FWMsgRun(, {|| aResRg := zPostRg(oJsProd) }, "Envio de saldo produto", "Por favor aguarde...")
        EndIf

		(_cAlsSB1)->(DbSkip())

    ENDDO

    (_cAlsSB1)->(DBCLOSEAREA())

    Conout("WSR004 - Integraçao de envio de saldo produto para RGLOG - Final "+DtoC(date())+" "+Time())

RETURN aResRg[1]


//******************************************
Static Function zPostRg(oJsProd)  //oJsProd
//******************************************
Local cUrl      := Alltrim(Getmv("CMV_WSR007"))
//Local cPathUrl  := Alltrim(Getmv("CMV_WMS023")) //Fora de uso, está tudo na URL
Local oJsRet    := JsonObject():New()
Local oJsonEnv  := JsonObject():New()  
Local aHeader   := {"Content-Type: application/json; charset=utf-8"}  //"Content-Type: application/json"
Local cRes      := Nil
Local cHeaderGet:= ""
Local nCont     := 0

oJsonEnv["usuario"] := Alltrim(Getmv("CMV_WSR009")) // Usuário
oJsonEnv["senha"]   := Alltrim(Getmv("CMV_WSR010")) // Senha encodada no Postman com o tipo Basic
oJsonEnv["produto"] := oJsProd

While Valtype(cRes) = "U"
    nCont++
    cRes := HttpPost( cUrl, "", oJsonEnv:toJson(), 60, aheader, @cHeaderGet)

    If nCont == 10
        Exit
    EndIf 
EndDo

if Valtype(cRes) = "U"
    Return {.f., "Não existe retorno do Host, excedido o numero de tentativas de conexão"}
EndIf

oJsRet:FromJSON(cRes)

if oJsRet:hasProperty("status") = .F.
    Return { .F., "Não retornou Status de Processamento:" + cRes}
Endif

if  oJsRet["status"] = 201 
    Return { .T., "Ok, processado" + cRes}
EndIF

if  oJsRet["status"] >= 400 .AND. oJsRet["status"] < 500 
    Return { .F., "Erro no corpo" + cRes}
EndIF

if  oJsRet["status"] >= 500 .AND. oJsRet["status"] < 600 
    Return { .F., "Erro interno do servidor RgLog" + cRes}
EndIF

Return


//******************************************
Static Function NotificaFalha(cMsgErr)  	// (cMailDestino	,cMailCopia	,cAssunto	,cHtml		,aAttach	,lMsgErro  ,lMsgOK		,Rotina,	Observação	, cReplyTo	)Local aMailDest     := StrTokArr( Alltrim(Getmv("CMV_WMS024")),  ";" )
//******************************************
Local aMailDest     := StrTokArr( Alltrim(Getmv("CMV_WSR013")),  ";" )
Local cMailDestino  := aMailDest[1]
Local cMailCopia    := ""
Local cAssunto	    := "Falha no envio do arquivo de integração de Produto com RGLog"
Local cHtml         := ""
Local aAttach       := ""
Local lMsgErro      := .F.
Local lMsgOK        := .F.
Local cObservacao   := ""
Local cReplyTo	    := ""
Local cRotina       := "I/A Prod"

    Aeval(aMailDest, {|cIt| cMailCopia += cIT + ";"}, 2, Len(aMailDest))

    cHtml := "<h2>"                                                                       
    cHtml +=    "  Olá " + cMailCopia +                                              "<br/>" 
    cHtml +=    "  Houve uma falha no envio dos arquivos de integração com a RG.      <br/>" 
    cHtml +=    "  Data da execução: " + dtoc(date())  + " " + time() + "             <br/>" 
    cHtml +=   "  Por favor, informe ao setor de T.I.                                 <br/>" 
    cHtml +=    "  Detalhe do erro:                                                   <br/>" 
    cHtml +=    "</h2>"                                                                                                                                   
    cHtml +=    "" +  cMsgErr  + "                                                    <br/>" 
    cHtml +=    " <h5>Esse email foi gerado pela rotina " + FunName() + " </h5>"       

    lRes := u_ZGENMAIL(cMailDestino	,cMailCopia	,cAssunto	,cHtml		,aAttach	,lMsgErro  ,lMsgOK		,cRotina,	cObservacao	, cReplyTo	)
return()
*/
