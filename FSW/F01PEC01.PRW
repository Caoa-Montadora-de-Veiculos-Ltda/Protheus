#INCLUDE "Totvs.ch"

/*/{Protheus.doc} F01PEC01
    Rotina para preencher campos customizados na tabela SE1.
@type    user function
@Autor   FSW - SP
@since   24/04/2026
@version 12.1.2410
@return  Nil
@history 21/12/2026; Wanderley M Silva; Chamado 001078 - so usa a regra da Z08 com Gera Banco = 1-Sim (Z08_GERBCO); com 2-Nao
         o titulo nasce bloqueado e sem dados bancarios, como na VEIA060.
/*/
User Function F01PEC01()

    //Declarando variáveis
    Local aDadSM0    As Array
    Local aArea      As Array
    Local aXblqPgt   As Array
    Local lDevolucao As Logical    
    Local cQuery   As Character
    Local cAlias   As Character
    Local cParcela As Character
    Local cXEmp    As Character   
    Local cXDivis  As Character   
    Local cXFil    As Character 
    Local cXNumAtr As Character  
    Local cXRefer  As Character 
    Local cXblqPgt As Character 
    Local cTpCaoa  As Character 
    Local cXChassi As Character 
    Local cXVend1  As Character 
    Local cXForma  As Character 
    Local cXHist   As Character 
    //Default cModulo := "VEI"

    //Atribuindo valor nas variáveis
    aDadSM0     := FWSM0Util():GetSM0Data(cEmpAnt, cFilNF, {"M0_CGC"})
    aArea       := {SE1->(FWGetArea()),SA1->(FWGetArea()),SA3->(FWGetArea()),SE4->(FWGetArea()),SED->(FWGetArea())}

    //Se é devolucao
    If cTipo == "D" 
        lDevolucao := .T.
    Else
        lDevolucao := .F.
    EndIf    

    //Tratativa para pegar a empresa
    cXEmp       := SubStr(cFilNF, 1, 4) 
    //Tratativa para pegar os 4 ultimos digitos do CGC e preencher o campo E1_XDIVIS do SE1.
    If Len(aDadSM0) > 0 .And. !Empty(aDadSM0[1][2])		 
        cXDivis := Right(AllTrim(aDadSM0[1][2]), 4)
    EndIf
    cQuery      := ""
    cAlias      := GetNextAlias()
    cParcela    := ""
    //Tratativa para pegar a filial
    cXFil       := SubStr(cFilNF, 7, 4)
    cXNumAtr    := ""
    cXRefer     := cDoc+"/"+cSerie 
    cXblqPgt    := ""
    cTpCaoa     := "" 
    cXChassi    := ""
    cXVend1     := "" 
    cXForma     := "" 
    cXHist      := ""  
    aXblqPgt    := {}          

    SE1->(DbSetOrder(1))
    SA1->(DbSetOrder(1))
    SA3->(DbSetOrder(1))
    SE4->(DbSetOrder(1))
    SED->(DbSetOrder(1))

    //Busca o chassi do veículo
    cXChassi := BuscaChassi(cDoc, cSerie)
    //Verifica se tem parcela
    cParcela := IIf(!Empty(SE1->E1_PARCELA),"/"+Alltrim(SE1->E1_PARCELA),"")

    //Se for devolucao 
    If lDevolucao
        cXNumAtr := NumAtribVei(SF2->(Recno()),"0") 
        cXNumAtr := cXNumAtr+ cParcela            
    Else
        cXNumAtr := SE1->E1_PEDIDO + cParcela
    EndIf    

    //Posiciona no cliente para pegar o nome
    If SA1->(MsSeek(FWxFilial("SA1")+ cCliFo+ cLoja))
        //Se for devolucao 
        If lDevolucao
            cXHist := "DEVOLUCAO REF. NF NUM: " + Alltrim(cDoc) + "/" + Alltrim(cSerie) + " - EMISSAO: " + dToc(SE1->E1_EMISSAO)
        Else        
            cXHist := "FATURAMENTO REF. NF NUM: " + Alltrim(cDoc) + "/" + Alltrim(cSerie) + " - EMISSAO: " + dToc(SE1->E1_EMISSAO) + " - CLIENTE: " + AllTrim(SA1->A1_NOME)
        EndIf
        //Posiciona no vendedor para pegar o nome
        If SA3->(MsSeek(FWxFilial("SA3")+ cVend))
            cXVend1 := SA3->A3_NOME  
        EndIf   
        //Posiciona na condição de pagamento para pegar a forma de pagamento 
        //e depois buscar a regra de bloqueio de pagamento na Z08  
        If SE4->(MsSeek(FWxFilial("SE4")+ cCondPgto))
            cXForma := SE4->E4_XFORMA
            //Posiciona na natureza para pegar o tipo de documento e 
            //depois buscar a regra de bloqueio de pagamento na Z08
            If SED->(MsSeek(FWxFilial("SED")+ SE1->E1_NATUREZ)) .And. !Empty(cXForma)
                cTpCaoa     := SED->ED_XTIPO
                //Chamado 001078 - .F. considera so a regra com Gera Banco = 1-Sim (Z08_GERBCO)
                aXblqPgt    := U_BuscaZ08(cTpCaoa,cXForma,cXEmp,.F.)
            EndIf 
        EndIf 
    EndIf  
    
    SE1->E1_XEMP    := cXEmp
    SE1->E1_XDIVIS  := cXDivis
    SE1->E1_XFIL    := cXFil
    SE1->E1_XNUMATR := cXNumAtr
    SE1->E1_XREFER  := cXRefer
    SE1->E1_XTPSAP  := cTpCaoa
    SE1->E1_XCHASSI := cXChassi
    SE1->E1_VEND1   := cVend
    SE1->E1_XVEND   := cXVend1
    SE1->E1_XFORMA  := cXForma
    SE1->E1_HIST    := cXHist

    If Len(aXblqPgt) > 0
        If !Empty(aXblqPgt[1]) 
            SE1->E1_XCONVEN     := aXblqPgt[1]
            SE1->E1_XBANCO      := aXblqPgt[2]
            SE1->E1_XAGENCIA    := aXblqPgt[3]
            SE1->E1_XNUMCON     := aXblqPgt[4]
            SE1->E1_XDVCTA      := aXblqPgt[5]
            SE1->E1_XCARCOB     := aXblqPgt[6]
            SE1->E1_XSUBCON     := aXblqPgt[7]
            SE1->E1_XBLQREC     := " "
        EndIf 
    Else 
        cXblqPgt        := "A" 
        SE1->E1_XBLQREC := cXblqPgt       
    EndIf   

    AEval(aArea, {|area| FWRestArea(area)})

Return
/*/{Protheus.doc} F01PEC02
    Chamado 000960 (GAP007): leva os campos customizados do titulo principal da nota
    para os titulos de imposto (abatimento: IR-, PI-, CF-, CS-...) da mesma nota.
    O F01PEC01 roda no M460IREN, so no titulo principal; os titulos de imposto sao
    gerados depois pelo padrao e ficavam com esses campos vazios.
    Chamado pelo M460FIM, com a SF2 posicionada. So preenche campo vazio.
@type    user function
@Autor   FSW - SP
@since   12/11/2026
@version 12.1.2410
@return  Nil
/*/
User Function F01PEC02()

    //Declarando variáveis
    Local aArea    As Array
    Local aCampos  As Array
    Local aValores As Array
    Local cPrefixo As Character
    Local cQuery   As Character
    Local cAlias   As Character
    Local cSubPai  As Character
    Local nPos     As Numeric
    Local nX       As Numeric

    If Empty(SF2->F2_DUPL)
        Return
    EndIf

    aArea    := {SE1->(FWGetArea()), FWGetArea()}
    aCampos  := {"E1_XEMP", "E1_XDIVIS", "E1_XFIL", "E1_XNUMATR", "E1_XREFER", "E1_XCHASSI", "E1_XVEND", "E1_XFORMA"}
    cPrefixo := IIf(Empty(SF2->F2_PREFIXO), SF2->F2_SERIE, SF2->F2_PREFIXO)

    //Titulo principal: mesmo prefixo, numero, cliente e loja, tipo que nao e abatimento
    cSubPai  := "SELECT MIN(PAI.R_E_C_N_O_) FROM " + RetSqlName("SE1") + " PAI " + CRLF
    cSubPai  += " WHERE PAI.E1_FILIAL  = IMP.E1_FILIAL "  + CRLF
    cSubPai  += "   AND PAI.E1_PREFIXO = IMP.E1_PREFIXO " + CRLF
    cSubPai  += "   AND PAI.E1_NUM     = IMP.E1_NUM "     + CRLF
    cSubPai  += "   AND PAI.E1_CLIENTE = IMP.E1_CLIENTE " + CRLF
    cSubPai  += "   AND PAI.E1_LOJA    = IMP.E1_LOJA "    + CRLF
    cSubPai  += "   AND PAI.E1_TIPO NOT LIKE '%-' "       + CRLF
    cSubPai  += "   AND PAI.D_E_L_E_T_ = ' ' "            + CRLF

    //De preferencia o da mesma parcela do imposto; se nao houver, o primeiro da nota
    cQuery   := "SELECT IMP.R_E_C_N_O_ RECIMP, " + CRLF
    cQuery   += "       COALESCE((" + cSubPai + " AND PAI.E1_PARCELA = IMP.E1_PARCELA), (" + cSubPai + ")) RECPAI " + CRLF
    cQuery   += "  FROM " + RetSqlName("SE1") + " IMP " + CRLF
    cQuery   += " WHERE IMP.E1_FILIAL  = '" + FWxFilial("SE1") + "' " + CRLF
    cQuery   += "   AND IMP.E1_PREFIXO = '" + cPrefixo + "' " + CRLF
    cQuery   += "   AND IMP.E1_NUM     = '" + SF2->F2_DUPL + "' " + CRLF
    cQuery   += "   AND IMP.E1_CLIENTE = '" + SF2->F2_CLIENTE + "' " + CRLF
    cQuery   += "   AND IMP.E1_LOJA    = '" + SF2->F2_LOJA + "' " + CRLF
    cQuery   += "   AND IMP.E1_TIPO LIKE '%-' " + CRLF
    cQuery   += "   AND IMP.D_E_L_E_T_ = ' ' "

    cQuery   := ChangeQuery(cQuery)
    cAlias   := MPSysOpenQuery(cQuery)

    While (cAlias)->(!EoF())
        If !Empty((cAlias)->RECPAI)
            //Le os valores do titulo principal
            SE1->(DbGoTo((cAlias)->RECPAI))
            aValores := {}
            For nX := 1 To Len(aCampos)
                nPos := SE1->(FieldPos(aCampos[nX]))
                AAdd(aValores, IIf(nPos > 0, SE1->(FieldGet(nPos)), Nil))
            Next nX

            //Grava no titulo de imposto o que estiver vazio
            SE1->(DbGoTo((cAlias)->RECIMP))
            If SE1->(Recno()) == (cAlias)->RECIMP .And. RecLock("SE1", .F.)
                For nX := 1 To Len(aCampos)
                    nPos := SE1->(FieldPos(aCampos[nX]))
                    If nPos > 0 .And. Empty(SE1->(FieldGet(nPos))) .And. !Empty(aValores[nX])
                        SE1->(FieldPut(nPos, aValores[nX]))
                    EndIf
                Next nX
                SE1->(MsUnlock())
            EndIf
        EndIf
        (cAlias)->(DbSkip())
    EndDo

    (cAlias)->(DbCloseArea())

    AEval(aArea, {|area| FWRestArea(area)})

Return
/*/{Protheus.doc} BuscaChassi
    Busacando o item da nota que retorna o chassi do veículo.
@type       function
@author     Ronaldo Dantas
@since      27/04/2026
@version    1.0
@param      cDoc,character, codigo do documento
@param      cSerie,character, série do documento
@return     cChassi,    character, Chassi do veículo
*/
Static Function BuscaChassi(cDoc, cSerie)
    //Declarando variáveis
    Local cChassi As Character
    Local cQry    As Character
    Local cAlias  As Character

    //Atribuindo valor nas variáveis
    cChassi := ""

    cQry    := "SELECT S.D2_NUMSERI CHASSI " + CRLF
    cQry    += "FROM " + RetSqlName("SD2") + "   S " + CRLF
    cQry    += " WHERE S.D2_DOC      = '" + cDoc + "' " + CRLF
    cQry    += "   AND S.D2_SERIE    = '" + cSerie + "' " + CRLF
    cQry    += "   AND S.D_E_L_E_T_  = ' ' "

    cQry        := ChangeQuery( cQry )    
    cAlias      := MPSysOpenQuery(cQry)

    (cAlias)->( DbGoTop() )
    If (cAlias)->( !EoF() ) 
        cChassi := (cAlias)->CHASSI
    EndIf    

    (cAlias)->( DbCloseArea() )   

Return cChassi
/*/{Protheus.doc} BuscaZ08
            Busacando a regra de bloqueio de pagamento na Z08.
@type       function
@author     Ronaldo Dantas
@since      24/04/2026
@version    1.0
@param      cTpCaoa, character  , Tipo de documento
@param      cXForma, character  , Forma de pagamento
@return     aPgt,    array      , Dados Bancários
/*/
User Function BuscaZ08( cTpCaoa     as character    ,;
                        cXForma     as character    ,;
                        cXEmp       as character    ,;
                        lGerBCO     as Logical       ;
                       )
    //Declarando variáveis
    Local cQry     As Character
    Local aPgt     As Array
    Local cAliaZ08 As Character

    Default lGerBCO := .T.  //Determina se vefica geração de dados bancários pelo campo Z08_GERBCO 

    aPgt    := {}

    //------------
    cQry    := "SELECT DISTINCT Z.Z08_TPPAGD,A.A6_COD,A.A6_AGENCIA,A.A6_NUMCON,A.A6_DVCTA, " + CRLF
    cQry    += "Z.Z08_CONVEN,Z08_SUBCON " + CRLF
    cQry    += "FROM " + RetSqlName("Z08") + " Z " + CRLF
    cQry    += "INNER JOIN " + RetSqlName("SA6") + " A ON SUBSTR(A.A6_FILIAL,1,4) = TRIM(Z.Z08_EMP) " + CRLF
    cQry    += "AND A.A6_COD = Z.Z08_BCO "+ CRLF
    cQry    += "AND A.A6_XBCOEM = Z.Z08_BCOEMP " + CRLF 
    cQry    += "AND A.D_E_L_E_T_ = ' ' " + CRLF
    cQry    += "WHERE Z.Z08_EMP    = '" + cXEmp + "' " + CRLF
    cQry    += "AND Z.Z08_TIPDOC = '" + cTpCaoa + "' " + CRLF
    cQry    += "AND Z.Z08_TPBC   = '" + cXForma + "' " + CRLF

    If !lGerBCO
        cQry    += "AND Z.Z08_GERBCO   = '1' "    //TESTE       
    Endif 

    cQry    += "AND Z.D_E_L_E_T_ = ' ' "
    //---

    cQry        := ChangeQuery( cQry )    
    cAliaZ08    := MPSysOpenQuery(cQry)   

    If (cAliaZ08)->( !EoF() )         
        
        aPgt := {   (cAliaZ08)->Z08_TPPAGD  ,;
                    (cAliaZ08)->A6_COD      ,; 
                    (cAliaZ08)->A6_AGENCIA  ,; 
                    (cAliaZ08)->A6_NUMCON   ,; 
                    (cAliaZ08)->A6_DVCTA    ,; 
                    (cAliaZ08)->Z08_CONVEN  ,; 
                    (cAliaZ08)->Z08_SUBCON   ;
                }

    EndIf    

    (cAliaZ08)->( DbCloseArea() )   

Return( aPgt )
