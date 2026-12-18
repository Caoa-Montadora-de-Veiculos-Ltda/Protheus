#Include 'Protheus.Ch'
#Include 'RwMake.Ch'
#Include 'Font.Ch'
#Include 'Colors.Ch'
#Include "TopConn.Ch"
#Include "TbiConn.CH"

/*/{Protheus.doc} ZFATF021
//Validação e preenchimento de campos da tabela SC6
@author Leonardo Miranda
@since 16/02/2023
@version 1.0
@return ${return}, ${return_description}
@param cAlias, characters, Alias da tabela corrente
@param nReg, numeric, recno do registro
@param nOpcx, numeric, opcao selecionada
@type function
/*/

************************
User Function NWFATDAD()
************************

Return(.T.)

************************
User Function ZFATF021()
************************

Local cQuery        As Character
Local cTrbAlias     As Character
Local cNumSeri      As Character
Local _cFilFRocha 	:= AllTrim(SuperGetMV("CMP_FIL301",,"2010033001"))


If Upper(Alltrim(FunName())) == "ZFATF019" .And. Upper(Alltrim(ProcName(11))) == "A410INCLUI" .And. !( AllTrim(FWCodFil()) $ _cFilFRocha ) //FRANCO DA ROCHA GAP474

    cNumSeri  := GDFieldGet("C6_NUMSERI",N,,aHeader,aCols)
    cTrbAlias := GetNextAlias()

    If !Empty(Alltrim(cNumSeri))
        cQuery := ""
        cQuery += " SELECT  VV1.VV1_FILIAL          AS FILIAL       ,                               "+(Chr(13)+Chr(10))
        cQuery += "         VV1.VV1_CHASSI          AS CHASSI       ,                               "+(Chr(13)+Chr(10))
        cQuery += "         VV1.VV1_CHAINT          AS CHASSIINT    ,                               "+(Chr(13)+Chr(10))
        cQuery += "         VV1.VV1_MODVEI          AS MODVEI       ,                               "+(Chr(13)+Chr(10))
        cQuery += "         TRIM(VV2.VV2_DESMOD)    AS DESCMOD      ,                               "+(Chr(13)+Chr(10))
        cQuery += "         VV1.VV1_CODMAR          AS MARCA        ,                               "+(Chr(13)+Chr(10))
        cQuery += "         TRIM(VE1.VE1_DESMAR)    AS DESCMAR      ,                               "+(Chr(13)+Chr(10))
        cQuery += "         VV1.VV1_SEGMOD          AS SEGMOD       ,                               "+(Chr(13)+Chr(10))
        cQuery += "         TRIM(VVX.VVX_DESSEG)    AS DESCSEG      ,                               "+(Chr(13)+Chr(10))
        cQuery += "         VV1.VV1_FABMOD          AS FABMOD       ,                               "+(Chr(13)+Chr(10))
        cQuery += "         VV2.VV2_COREXT          AS COREXT       ,                               "+(Chr(13)+Chr(10))
        cQuery += "         TRIM(VX1.VX5_DESCRI)    AS DESCEXT      ,                               "+(Chr(13)+Chr(10))
        cQuery += "         VV2.VV2_CORINT          AS CORINT       ,                               "+(Chr(13)+Chr(10))
        cQuery += "         TRIM(VX2.VX5_DESCRI)    AS DESCINT      ,                               "+(Chr(13)+Chr(10))
        cQuery += "         VVP.VVP_VALTAB          AS VALTAB       ,                               "+(Chr(13)+Chr(10))
        cQuery += "         VVP.VVP_BASEST          AS BASEST                                       "+(Chr(13)+Chr(10))
        cQuery += " FROM    "+RetSqlName("VV1")+" VV1                                               "+(Chr(13)+Chr(10))
        cQuery += "         INNER JOIN                                                              "+(Chr(13)+Chr(10))
        cQuery += "         "+RetSqlName("VV2")+" VV2  ON   '"+xFilial("VV2")+"' = VV2.VV2_FILIAL   "+(Chr(13)+Chr(10))
        cQuery += "                                     AND VV1.VV1_CODMAR       = VV2.VV2_CODMAR   "+(Chr(13)+Chr(10))
        cQuery += "                                     AND VV1.VV1_MODVEI       = VV2.VV2_MODVEI   "+(Chr(13)+Chr(10))
        cQuery += "                                     AND VV1.VV1_SEGMOD       = VV2.VV2_SEGMOD   "+(Chr(13)+Chr(10))
        cQuery += "                                     AND VV1.D_E_L_E_T_       = VV2.D_E_L_E_T_   "+(Chr(13)+Chr(10))
        cQuery += "         LEFT JOIN                                                               "+(Chr(13)+Chr(10))
        cQuery += "         "+RetSqlName("VX5")+" VX1 ON    '"+xFilial("VX5")+"' = VX1.VX5_FILIAL   "+(Chr(13)+Chr(10))
        cQuery += "                                     AND '067'                = VX1.VX5_CHAVE    "+(Chr(13)+Chr(10))
        cQuery += "                                     AND VV2.VV2_COREXT       = VX1.VX5_CODIGO   "+(Chr(13)+Chr(10))
        cQuery += "                                     AND VV1.D_E_L_E_T_       = VX1.D_E_L_E_T_   "+(Chr(13)+Chr(10))
        cQuery += "         LEFT JOIN                                                               "+(Chr(13)+Chr(10))
        cQuery += "         "+RetSqlName("VX5")+" VX2 ON    '"+xFilial("VX5")+"' = VX2.VX5_FILIAL   "+(Chr(13)+Chr(10))
        cQuery += "                                     AND '066'                = VX2.VX5_CHAVE    "+(Chr(13)+Chr(10))
        cQuery += "                                     AND VV2.VV2_CORINT       = VX2.VX5_CODIGO   "+(Chr(13)+Chr(10))
        cQuery += "                                     AND VV1.D_E_L_E_T_       = VX2.D_E_L_E_T_   "+(Chr(13)+Chr(10))
        cQuery += "         LEFT JOIN                                                               "+(Chr(13)+Chr(10))
        cQuery += "         "+RetSqlName("VE1")+" VE1  ON  '"+xFilial("VE1")+"'  = VE1.VE1_FILIAL   "+(Chr(13)+Chr(10))
        cQuery += "                                    AND VV1.VV1_CODMAR        = VE1.VE1_CODMAR   "+(Chr(13)+Chr(10))
        cQuery += "                                    AND VV1.D_E_L_E_T_        = VE1.D_E_L_E_T_   "+(Chr(13)+Chr(10))
        cQuery += "         LEFT JOIN                                                               "+(Chr(13)+Chr(10))
        cQuery += "         "+RetSqlName("VVX")+" VVX  ON  '"+xFilial("VVX")+"'  = VVX.VVX_FILIAL   "+(Chr(13)+Chr(10))
        cQuery += "                                    AND VV1.VV1_CODMAR        = VVX.VVX_CODMAR   "+(Chr(13)+Chr(10))
        cQuery += "                                    AND VV1_SEGMOD            = VVX.VVX_SEGMOD   "+(Chr(13)+Chr(10))
        cQuery += "                                    AND VV1.D_E_L_E_T_        = VVX.D_E_L_E_T_   "+(Chr(13)+Chr(10))
        cQuery += "         LEFT JOIN                                                               "+(Chr(13)+Chr(10))
        cQuery += "         "+RetSqlName("VVP")+" VVP  ON  '"+xFilial("VVP")+"'  = VVP.VVP_FILIAL   "+(Chr(13)+Chr(10))
        cQuery += "                                    AND VV1.VV1_CODMAR        = VVP.VVP_CODMAR   "+(Chr(13)+Chr(10))
        cQuery += "                                    AND VV1.VV1_MODVEI        = VVP.VVP_MODVEI   "+(Chr(13)+Chr(10))
        cQuery += "                                    AND VV1.VV1_SEGMOD        = VVP.VVP_SEGMOD   "+(Chr(13)+Chr(10))
        cQuery += "                                    AND VV1.VV1_FABMOD        = VVP.VVP_FABMOD   "+(Chr(13)+Chr(10))
        cQuery += "                                    AND VV1.D_E_L_E_T_        = VVP.D_E_L_E_T_   "+(Chr(13)+Chr(10))
        cQuery += " WHERE   VV1.VV1_FILIAL          = '"+xFilial("VV1")+"'                          "+(Chr(13)+Chr(10))
        cQuery += "     AND VV1.VV1_CHASSI          = '"+Alltrim(cNumSeri)+"'                       "+(Chr(13)+Chr(10))
        cQuery += "     AND VV1.D_E_L_E_T_          = ' '                                           "+(Chr(13)+Chr(10))
        If Select(cTrbAlias) <> 0 ; (cTrbAlias)->(DbCloseArea()) ; EndIf
        DbUseArea( .T., "TOPCONN", TcGenQry( ,, cQuery ), cTrbAlias, .F., .T. )

        GDFieldPut("C6_XPRCTAB" , (cTrbAlias)->VALTAB  , N) ; GDFieldPut("C6_XVLRPRD" , (cTrbAlias)->VALTAB  , N)
        GDFieldPut("C6_XCODMAR"	, (cTrbAlias)->MARCA   , N) ; GDFieldPut("C6_XDESMAR" , (cTrbAlias)->DESCMAR , N)
        GDFieldPut("C6_XCORINT"	, (cTrbAlias)->CORINT  , N) ; GDFieldPut("C6_XCOREXT" , (cTrbAlias)->COREXT  , N)
        GDFieldPut("C6_XMODVEI" , (cTrbAlias)->MODVEI  , N) ; GDFieldPut("C6_XDESMOD" , (cTrbAlias)->DESCMOD , N)
        GDFieldPut("C6_XSEGMOD"	, (cTrbAlias)->SEGMOD  , N) ; GDFieldPut("C6_XDESSEG" , (cTrbAlias)->DESCSEG , N)
        GDFieldPut("C6_XFABMOD"	, (cTrbAlias)->FABMOD  , N) ; GDFieldPut("C6_XGRPMOD" , ""                   , N)
        GDFieldPut("C6_XDGRMOD" , ""                   , N) ; GDFieldPut("C6_XBASST"  , (cTrbAlias)->BASEST  , N)
        CalcRev((cTrbAlias)->VALTAB)
        If Select(cTrbAlias) <> 0 ; (cTrbAlias)->(DbCloseArea()) ; EndIf
    EndIf
EndIf

Return(.T.)

/*/{Protheus.doc} CalcRev
Cálculo reverso do preço do veículo na linha do pedido (MATA410 pelo ZFATF019).
A regra fica em U_ZVEIF010 (ZVEIF010.tlpp); aqui são lidos e gravados os campos
da linha posicionada (aCols).
@type Function
@author Leonardo Miranda
@since 16/02/2023
@param nValorPre, numeric, Valor de tabela do veículo (VVP_VALTAB)
/*/
Static Function CalcRev(nValorPre)

Local aArea    := {SA1->(GetArea()),GetArea()}
Local jPar     := JsonObject():New()
Local jRet     := Nil
Local nVlrRet  := 0
Local cProduto := GDFieldGet("C6_PRODUTO",N,,aHeader,aCols)
Local cTes     := GDFieldGet("C6_TES"    ,N,,aHeader,aCols)

jPar["nItem"]    := 1
jPar["nValor"]   := nValorPre
jPar["cTipVen"]  := M->C5_XTIPVEN
jPar["cCliente"] := M->C5_CLIENTE
jPar["cLoja"]    := M->C5_LOJACLI
jPar["cCodMar"]  := GDFieldGet("C6_XCODMAR",N,,aHeader,aCols)
jPar["cModVei"]  := GDFieldGet("C6_XMODVEI",N,,aHeader,aCols)
jPar["cSegMod"]  := GDFieldGet("C6_XSEGMOD",N,,aHeader,aCols)
jPar["cFabMod"]  := GDFieldGet("C6_XFABMOD",N,,aHeader,aCols)
jPar["cGrpMod"]  := GDFieldGet("C6_XGRPMOD",N,,aHeader,aCols)
jPar["nBaseSt"]  := GDFieldGet("C6_XBASST" ,N,,aHeader,aCols) //Base de ST fixa (conceito de ICMS pauta)

jRet := U_ZVEIF010(jPar, Nil, {|| F21Carga(cProduto, cTes, nValorPre)})

If jRet["cMetodo"] == "DIRETA"
	MaFisRecal("",1)
ElseIf jRet["cMetodo"] == "ATACADO" .Or. jRet["cMetodo"] == "ZFM"
	nVlrRet := Round(jRet["nPrecoUnit"],2)
	GDFieldPut("C6_XVLRPRD" , nValorPre                                    ,N)
	GDFieldPut("C6_XVLRMVT" , nVlrRet                                      ,N)
	GDFieldPut("C6_XVLRVDA" , nValorPre - ((jRet["nAlqIcm"]/100) * nVlrRet),N)
	GDFieldPut("C6_PRCVEN"  , nVlrRet                                      ,N)
	GDFieldPut("C6_PRUNIT"  , nVlrRet                                      ,N)
	GDFieldPut("C6_VALOR"   , nVlrRet                                      ,N)
	GDFieldPut("C6_QTDVEN"  , 1                                            ,N)
EndIf

aEval(aArea,{|x| RestArea(x)})

Return()

/*/{Protheus.doc} F21Carga
Carrega o item da linha do pedido na MATXFIS para o cálculo reverso.
@type Function
@author Leonardo Miranda
@since 16/02/2023
@param cProduto, character, Código do produto
@param cTes, character, TES da linha
@param nValorPre, numeric, Valor do item
@return array, Exceção fiscal do item (MaExcecao)
/*/
Static Function F21Carga(cProduto, cTes, nValorPre)

Local jCarga := JsonObject():New()

jCarga["nItem"]    := 1
jCarga["nValor"]   := nValorPre
jCarga["cCliente"] := M->C5_CLIENTE
jCarga["cLoja"]    := M->C5_LOJACLI
jCarga["cProduto"] := cProduto
jCarga["cTes"]     := cTes
jCarga["cRotRel"]  := "VA060"
jCarga["aTabRel"]  := {"VRJ","VRK"}

Return U_ZVF10FIS(jCarga)
