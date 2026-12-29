#include "TOTVS.CH"

//------------------------------------------------------------------------------
/*/{Protheus.doc} FA050IMP
	ponto de entrada na alteracao de natureza no contas a pagar
	@type		User Function
	@author		Pedro Oliveira
	@since		22/07/2026
	@history 11/12/2026, Joni, Chamado 001068: preenche o Tip Doc CAOA (E2_XTPSAP) pela natureza digitada (ED_XTIPO)
/*/
//------------------------------------------------------------------------------
User Function FA050IMP()

    local aArea     := GetArea() as Array
    local nSaldoPa  := 0 as Numeric
    local nTotalGr  := 0 as Numeric
    local nTotPed   := 0 as Numeric
    local aParcelas := {} as Array
    local lcalcimp  := fGetCalc()

    if IsInCallStack("U_F0119907") .AND. M->E2_VALOR <= 0

        nTotalGr    := getTotalGr( FWxFilial("SE2") ,SC7->C7_NUM,SC7->C7_FORNECE        ,SC7->C7_LOJA )
        nTotPed     := ( U_fRetTotPed( SC7->C7_FILIAL,SC7->C7_NUM   ,SC7->C7_FORNECE    ,SC7->C7_LOJA ) - nTotalGr )
        aParcelas   := Condicao( nTotPed    ,SC7->C7_COND )

        If Len(aParcelas) > 0
            nSaldoPa  := aParcelas[1][2]
        else
            nSaldoPa := nTotPed
        Endif

        M->E2_VALOR := nSaldoPa
        M->E2_SALDO := M->E2_VALOR
        M->E2_VLCRUZ := xMoeda(M->E2_VALOR,M->E2_MOEDA,1,M->E2_EMISSAO,,M->E2_TXMOEDA)

        //inicio Chamado 1042 - Se a natureza calcula impostos atualiza os campos de valor dos impostos e o valor total do titulo
        If lcalcimp
            //Manter nesta ordem da chamada destas funcoes
            fX3Valor("E2_VALOR", M->E2_VALOR)
            fX3Nature(M->E2_NATUREZ)
        Endif
        //fim chamado 1042
    end

    //Chamado 001068 - Tip Doc CAOA pela natureza. O FA050Natur so atualiza o cOldNaturez depois deste ponto de entrada
    U_TpDocNat( Type("cOldNaturez") == "C" .And. !(AllTrim(cOldNaturez) == AllTrim(M->E2_NATUREZ)) )

    RestArea(aArea)

return

//------------------------------------------------------------------------------
/*/{Protheus.doc} TpDocNat
	Chamado 001068 - Na inclusao/alteracao em tela, preenche o Tip Doc CAOA (E2_XTPSAP) com o tipo da natureza (ED_XTIPO).
	Depto/Finalidade continua prevalecendo (Chamado 733): com Finalidade informada, so preenche se o Tip Doc estiver vazio.
	Sem Finalidade, preenche quando o Tip Doc esta vazio ou quando a natureza foi trocada (nao desfaz o tipo digitado pelo usuario).
	Rotina automatica, Autoware (fExecTit) e TSC (U_F0192731) ficam como estao.
	@type		User Function
	@author		Joni
	@since		11/12/2026
	@param		lTrocou, Logical, .T. se a natureza do titulo foi trocada
/*/
//------------------------------------------------------------------------------
User Function TpDocNat(lTrocou)

    Local aAreaSED := {}
    Local cTipo    := ""

    Default lTrocou := .F.

    If IsBlind() .Or. (Type("lF050Auto") == "L" .And. lF050Auto) .Or. FwIsInCallStack("U_F0192731") .Or. FwIsInCallStack("fExecTit")
        Return Nil
    EndIf

    If Type("M->E2_XTPSAP") <> "C" .Or. Type("M->E2_XFINAL") <> "C" .Or. Empty(M->E2_NATUREZ)
        Return Nil
    EndIf

    If Empty(M->E2_XTPSAP) .Or. (lTrocou .And. Empty(M->E2_XFINAL))
        aAreaSED := SED->(GetArea())
        cTipo    := Posicione("SED", 1, xFilial("SED") + M->E2_NATUREZ, "ED_XTIPO")
        SED->(RestArea(aAreaSED))

        If !Empty(cTipo)
            M->E2_XTPSAP := cTipo
        EndIf
    EndIf

Return Nil

/*/{Protheus.doc} getTotalGr
    Função para retornar o total de parcelas de um pedido de compra
    @param cFilPed - Filial do pedido de compra
    @param cPedCmp - Numero do pedido de compra
    @param cCodFor - Codigo do fornecedor
    @param cLoja - Loja do pedido de compra
    @return nTotalGr - Total de parcelas do pedido de compra
*/
static function getTotalGr(cFilPed as Character, cPedCmp as Character, cCodFor as Character, cLoja as Character) as Numeric
    local nTotalGr := 0 as Numeric
    local cQuery := "" as Character
    local oQuery := nil as Object
    local cAlias := "" as Character

    cQuery := "SELECT sum(SE2.E2_VALOR) as TOTAL "
    cQuery += " FROM " + RetSqlName("SE2") + " SE2"
    cQuery += " WHERE SE2.D_E_L_E_T_ = ' ' "
    cQuery += " AND SE2.E2_FILIAL  = ? "
    cQuery += " AND SE2.E2_XPEDCOM = ? "
    cQuery += " AND SE2.E2_FORNECE = ? "
    cQuery += " AND SE2.E2_LOJA    = ? "

    oQuery := FWExecStatement():new(cQuery)

    oQuery:setString(1, cFilPed)
    oQuery:setString(2, cPedCmp)
    oQuery:setString(3, cCodFor)
    oQuery:setString(4, cLoja)
    
    cAlias := oQuery:openAlias()
    oQuery:destroy()
    nTotalGr := (cAlias)->TOTAL

    (cAlias)->(DbCloseArea())

return nTotalGr

/*
    Verifica se a natureza calcula impostos
*/
Static Function fGetCalc()

    Local lCalc := .F.

    Do Case 
        Case AllTrim(Posicione("SED", 1, xFilial("SED") + M->E2_NATUREZ,"ED_CALCIRF")) == "S" //Calcula IR
            lCalc := .T.
        Case AllTrim(Posicione("SED", 1, xFilial("SED") + M->E2_NATUREZ,"ED_CALCISS")) == "S" //Calcula ISS
            lCalc := .T.
        Case AllTrim(Posicione("SED", 1, xFilial("SED") + M->E2_NATUREZ,"ED_CALCINS")) == "S" //Calcula INSS
            lCalc := .T.
        Case AllTrim(Posicione("SED", 1, xFilial("SED") + M->E2_NATUREZ,"ED_CALCCSL")) == "S" //Calcula CSLL
            lCalc := .T.
        Case AllTrim(Posicione("SED", 1, xFilial("SED") + M->E2_NATUREZ,"ED_CALCCOF")) == "S" //Calcula COFINS
            lCalc := .T.
        Case AllTrim(Posicione("SED", 1, xFilial("SED") + M->E2_NATUREZ,"ED_CALCPIS")) == "S" //Calcula PIS
    EndCase

Return lCalc

/*
    Chama a validação padrão (X3_VALID) e atualiza o campo valor.
*/
Static Function fX3Valor(cCampo, xValor)
    Local cValid     := AllTrim(GetSX3Cache(cCampo, "X3_VALID"))
    Local cVldUser   := AllTrim(GetSX3Cache(cCampo, "X3_VLDUSER"))
    Local cExpressao := ""
    Local cMemVar    := "M->" + AllTrim(cCampo)
    Local cOldReadVar:= __ReadVar
    Local lRet       := .T.
    Local bError     := ErrorBlock({|e| Break(e)})

    If !Empty(cValid)
        cExpressao := "(" + cValid + ")"
    EndIf

    If !Empty(cVldUser)
        cExpressao += Iif(!Empty(cExpressao), " .And. ", "") + "(" + cVldUser + ")"
    EndIf

    If Empty(cExpressao)
        Return .T.
    EndIf

    &(cMemVar) := xValor
    __ReadVar  := cMemVar

    Begin Sequence
        lRet := &(cExpressao)
    Recover Using oErro
        lRet := .F.
        ConOut("Erro ao avaliar X3_VALID do campo " + cCampo + ": " + oErro:Description)
    End Sequence

    __ReadVar := cOldReadVar
    ErrorBlock(bError)
Return lRet

/*
    Chama a validação padrão (X3_VALID) para atualização dos valores de impostos calculados pela natureza.
*/
Static Function fX3Nature(cCodNat)
    Local aArea      := GetArea()
    Local cValidSis  := AllTrim(GetSX3Cache("E2_NATUREZ", "X3_VALID"))
    Local cValidUsr  := AllTrim(GetSX3Cache("E2_NATUREZ", "X3_VLDUSER"))
    Local cReadBkp   := IIf(Type("__ReadVar") == "C", __ReadVar, "")
    Local lRet       := .T.

    Default cCodNat  := "10101" // Exemplo de código de natureza

    // 1. Prepara o contexto de memória que as funções padrão esperam
    __ReadVar     := "M->E2_NATUREZ"
    M->E2_NATUREZ := cCodNat

    // 2. Executa a validação padrão do sistema (X3_VALID)
    If !Empty(cValidSis)
        lRet := &(cValidSis)
    EndIf

    // 3. Executa a validação de usuário (X3_VLDUSER), se a padrão passou
    If lRet .And. !Empty(cValidUsr)
        lRet := &(cValidUsr)
    EndIf

    // Restaura a variável de leitura original e a área
    __ReadVar := cReadBkp
    RestArea(aArea)

Return lRet
