#INCLUDE "Protheus.ch"
#INCLUDE "TopConn.ch"
#include "rwmake.ch"

/*/
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  ³CMVCOM02   º Autor ³ TOTVS             º Data ³  16/05/19   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDescricao ³ Valida o capex na solicitacao de compras                   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³ CAOA                                                       º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
/*/
User function CMVCOM02(nOpt,cCapex,cLote,cItem)

Local cCcSol := Acols[n,aScan(aHeader,{|x| AllTrim(x[2])=="C1_CC"})]
Local cAliasTrb := GetNextAlias()
Local cQry := ""
Local lRet := .F.
//cCapex := M->C1_XCAPEX

If nOpt == 1
    cQry := "SELECT DISTINCT AKD_LOTE AS CAMPO FROM "+RetSqlName("AKD")+" WHERE "
    cQry += "AKD_TPSALD='OR' AND AKD_CC='"+cCcSol+"' AND AKD_LOTE='"+cLote+"' AND "
    If !Empty(cItem)
        cQry += "AKD_ID='"+cItem+"' AND "
    EndIf
    cQry += "AKD_FILIAL='"+xFilial("AKD")+"' AND D_E_L_E_T_ <> '*' "
ElseIf nOpt == 2
    cQry := "SELECT DISTINCT AKD_CODPLA AS CAMPO FROM "+RetSqlName("AKD")+" WHERE "
    cQry += "AKD_TPSALD='OR' AND AKD_CC='"+cCcSol+"' AND AKD_CODPLA='"+cCapex+"' AND "
    cQry += "AKD_FILIAL='"+xFilial("AKD")+"' AND D_E_L_E_T_ <> '*' "
EndIf

DbUseArea( .T., 'TOPCONN', TcGenQry(,,cQry), cAliasTrb, .T., .F. )

(cAliasTrb)->(dbGoTop())
While (cAliasTrb)->( !Eof() )
    If !Empty((cAliasTrb)->CAMPO)
        lRet := .T.
    EndIf
    (cAliasTrb)->(dbSkip())
EndDo
(cAliasTrb)->(dbCloseArea())

Return(lRet)

/*/
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  ³CMVCOM02   º Autor ³ TOTVS             º Data ³  16/05/19   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDescricao ³ Valida o capex na solicitacao de compras                   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³ CAOA                                                       º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
/*/
User Function CMVLDA2BL(cYesNo)

Local lRet := .F.
If M->A2_BLQCMP = cYesNo .And. M->A2_BLQCSC = cYesNo .And. M->A2_BLQFIN = cYesNo .And. M->A2_BLQFIS = cYesNo
    lRet := .T.
EndIf
Return(lRet)

/*/
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  ³CMVCOM02   º Autor ³ TOTVS             º Data ³  16/05/19   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDescricao ³ Valida o capex na solicitacao de compras                   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³ CAOA                                                       º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
/*/
User Function CMVBCOM02()

Local cGrupC := Acols[n,aScan(aHeader,{|x| AllTrim(x[2])=="C1_XGRUPCO"})]
Local cUsrCm := Posicione("SY1",1,xFilial("SY1")+M->C1_XCODCOM,"Y1_USER")
Local cGrpCm := Posicione("SAJ",2,xFilial("SAJ")+cUsrCm,"AJ_GRCOM")
Local lRet   := cGrupC==cGrpCm .Or. Empty(cGrupC)

If !lRet
    MsgStop("Comprador não pertence ao grupo de compras "+cGrupC)
EndIf
Return(lRet)

/*/
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  ³CMVCOM02   º Autor ³ TOTVS             º Data ³  16/05/19   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDescricao ³ Valida o capex na solicitacao de compras                   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³ CAOA                                                       º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
/*/
User Function CMVCCOM02(cTpMov)

Local cTipoC := Acols[n,aScan(aHeader,{|x| AllTrim(x[2])=="C8_XTPSC"})]
Local cAliasTrb := GetNextAlias()
Local cQry := ""
Local lRet := .F.
Default cTpMov := M->C8_XOPER  

//MIT031 ID244 - 13/11/2026: o FM_CLASGRU nao existe no dicionario da SFM (conferido no DESENV); a classificacao
//da regra passou a ser o FM_XTPSC (mesma lista do C1_XTPSC/C8_XTPSC). Sem o campo, so confere o tipo de operacao.
cQry := "SELECT DISTINCT FM_ID AS CAMPO FROM "+RetSqlName("SFM")+" WHERE "
cQry += "FM_TIPO='"+cTpMov+"' AND "
If SFM->(FieldPos("FM_XTPSC")) > 0
    //regra sem classificacao vale para todas (mesmo criterio do motor U_fsTesInt / ZFATF042)
    cQry += "(FM_XTPSC='"+cTipoC+"' OR FM_XTPSC=' ') AND "
EndIf
cQry += "FM_FILIAL='"+xFilial("SFM")+"' AND D_E_L_E_T_ <> '*' "

DbUseArea( .T., 'TOPCONN', TcGenQry(,,cQry), cAliasTrb, .T., .F. )

(cAliasTrb)->(dbGoTop())
While (cAliasTrb)->( !Eof() )
    If !Empty((cAliasTrb)->CAMPO)
        lRet := .T.
    EndIf
    (cAliasTrb)->(dbSkip())
EndDo
(cAliasTrb)->(dbCloseArea())

If !lRet
    MSgStop("Tipo de Operação não corresponde à classificação da solicitação")
EndIf

Return(lRet)

/*/
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  ³CMVCOM02   º Autor ³ TOTVS             º Data ³  16/05/19   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDescricao ³ Valida o capex na solicitacao de compras                   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³ CAOA                                                       º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
/*/
User Function CMVDCOM02(cCCSol, lVal)

    Local lCCApr    := GetNewPar("MV_CAPVOBR", .T.)
    Local cHelpMsg  := ""
    Local cHelpSol  := ""
    Local cQry      := ""
    Local lRet      := .T.
    Local xRet

    Default lVal := .F.

    //Id 610 - Caso seja a função CN121VldChk não executa validação pois o centro de custo 
    //informado no cadastro do contrato pode ser inválido. Deve validar somente na confirmação ou alteração de linha
    If (!(FwIsInCallStack("CNTA121")) .And. lVal .And. VlExecAuto()) .Or. FwIsInCallStack("Cn121VldChk")
        Return .T.
    EndIf

    //Validação do Intercompany
    If !(Empty(cCCSol))
        lRet := (FwCodEmp() == Posicione("CTT", 1, FwXFilial("CTT") + CCcSol, "CTT_XEMPRE"))
    EndIf

    If lVal
        If !lRet
            cHelpMsg := "Centro de Custo " + AllTrim(cCCSol) + " não atende a regra de Intercompany."
            cHelpSol := "Informe um Centro De Custo que atenda a regra informada."
            Help(Nil, Nil, "Centro de Custo", Nil, cHelpMsg, 1, 0, Nil, Nil, Nil, Nil, Nil, {cHelpSol})
        EndIf
        xRet := lRet
    Else
        xRet := Iif(lRet, cCCSol, Space(TamSX3("C1_CC")[1]))
    EndIf

    //Validação do CC com Grupo de Aprovador
    If lRet .And. lCCApr
        lRet := .F.
        cQry := "SELECT DISTINCT DBL_CC AS CC "
        cQry += " FROM " + RetSQLName("DBL")
        cQry += " WHERE DBL_FILIAL = ? "
        cQry +=   " AND DBL_CC = ? "
        cQry +=   " AND D_E_L_E_T_ = ? "

        lRet := !(Empty(MpSysExecScalar(ChangeQuery(cQry), "CC", {FwXFilial("DBL"), cCcSol, Space(1)})))

        If lVal
            If !(xRet := lRet)
                cHelpMsg := "Centro de Custo " + AllTrim(cCCSol) + " não possui Grupo de Aprovação."
                cHelpSol := "Informe um Centro de Custo que possua Grupo de Aprovação para prosseguir."
                Help(Nil, Nil, "Centro de Custo", Nil, cHelpMsg, 1, 0, Nil, Nil, Nil, Nil, Nil, {cHelpSol})
            EndIf
            xRet := lRet
        Else
            xRet := IIf(lRet, cCCSol, Space(11))
        EndIf
    EndIf

Return xRet

/*/
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  ³CMVCOM02   º Autor ³ TOTVS             º Data ³  16/05/19   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDescricao ³ Valida o capex na solicitacao de compras                   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³ CAOA                                                       º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
/*/
User Function CMVECOM02(cProduto)

Local cGrProd := Posicione("SB1",1,xFilial("SB1")+cProduto,"B1_GRUPO")
Local cCodCmp := Posicione("SBM",1,xFilial("SBM")+cGrProd,"BM_CODCOMP")
Local cUsrCm  := Posicione("SY1",1,xFilial("SY1")+cCodCmp,"Y1_USER")
Local cGrpCm  := Posicione("SAJ",2,xFilial("SAJ")+cUsrCm,"AJ_GRCOM")

Return(cGrpCm)

/*/
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  ³CMVCOM02   º Autor ³ TOTVS             º Data ³  16/05/19   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDescricao ³ Valida o capex na solicitacao de compras                   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³ CAOA                                                       º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
/*/
User Function CMVFCOM02(cCodProd)

Local lRet := .T.

CNB->(dbSetOrder(6))
CNB->(dbSeek(xFilial("CNB")+cCodProd))
While lRet .And. CNB->(!Eof()) .And. CNB->(CNB_FILIAL+CNB_PRODUT) == xFilial("CNB")+cCodProd
    If CNB->CNB_SLDMED > 0 .And. CNB->CNB_ATIVO == "1"
        lRet := .F.
    EndIf
    CNB->(dbSkip())
EndDo

If !lRet    
    lRet := MsgYesNo("Atenção: Localizamos o produto "+AllTrim(cCodProd)+" em um contrato vigente. Utilize a medição do módulo de contratos."+chr(13)+chr(10)+"Caso deseje continuar, essa solicitação será reavaliada pela equipe de compras."+chr(13)+chr(10)+chr(13)+chr(10)+"Continua?")
EndIf

Return(lRet)


/*/{Protheus.doc} VlExecAuto
Valida se é uma execução automática e se deve seguir a execução da validação do centro de custo.

@type       User Function
@author     Rafael Riego
@since      09/12/2025
@return     logical, verdadeiro caso não deva seguir
/*/
Static Function VlExecAuto() As Logical

    Local cCampo        As Character
    Local lRetorno      As Logical
    Local nPosRateio    As numeric

    lRetorno := .F.

    If IsBlind()
        cCampo  := IIf(FwIsInCallStack("MATA120"), "C7_RATEIO", "C1_RATEIO")
        //se o array da rotina automática recebeu o campo RATEIO verifica
        If Type("aAutoItens") == "A" .And. (nPosRateio := AScan(aAutoItens[n], {|header| AllTrim(header[1]) == cCampo})) > 0
            lRetorno := aAutoItens[n][nPosRateio][2] == "1"
        //Caso não, olha o campo rateio presente no aCols principal 
        ElseIf Type("aCols") == "A" .And. (nPosRateio := AScan(aHeader, {|header| AllTrim(header[2]) == cCampo})) > 0
            lRetorno := aCols[n][nPosRateio] == "1"
        EndIf
    EndIf

Return lRetorno
