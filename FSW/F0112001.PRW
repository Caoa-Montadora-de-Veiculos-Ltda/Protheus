#Include "TOTVS.ch"
#Include "FWMVCDEF.ch"

Static __cCodigo    := ""

/*/{Protheus.doc} F0112001
Chamada no ponto de entrada MT110VLD para obter o código da solicitação de compra.

@author Rafael Riego
@since  14/05/2026
@param  cIdRotina, character, rotina que está sendo executada (MATA110)
@return logical, verdadeiro caso tenha conseguido obter o código
/*/
User Function F0112001(nOperacao As Numeric) As Logical

    Local lOk   As Logical
    Local nPos  As Numeric

    lOk := .T.

    //Somente inclusão ou Cópia
    If nOperacao == 3 .Or. nOperacao == 8
        //1. Caso SEJA ExecAuto mas o código da solicitação não tenha sido informada
        //2. Caso NÃO seja ExecAuto;
        If (l110Auto .And. ((nPos := AScan(aAutoCab, {|campo| campo[1] == "C1_NUM"})) == 0 .Or. Empty(aAutoCab[nPos][2]))) .Or.;
            !l110Auto

            //Caso a rotina não seja abortada retorna o código correto
            If (lOK := U_F0112002("MATA110"))
                cA110Num := __cCodigo //Recupera através da static
            EndIf
        EndIf
    EndIf

Return lOk

/*/{Protheus.doc} F0112002
Inicializa o código único da rotina MATA110.

@author Rafael Riego
@since  14/05/2026
@param  cIdRotina, character, rotina que está sendo executada (MATA110)
/*/
User Function F0112002(cIdRotina As Character)

    Local cIdCampo      As Character
    Local cLockByNam    As Character
    Local cMensagem     As Character
    Local cMensagem2    As Character
    Local lOK           As Logical
    Local nTentativa    As Numeric

    nTentativa  := 0
    lOK         := .T.
    cMensagem   := "Não foi possível obter numeração única "

    If cIdRotina == "MATA110"
        cIdCampo    := "C1_NUM"
        cLockByNam  := "MATA110_UNICOD"
        cMensagem2  := "da Solicitação de Compra"
    EndIf

    cMensagem += cMensagem2 + ". Deseja tentar novamente?"

    //Garantia de apenas uma execução simultanea para garantir a numeração e gravar
    While AlwaysTrue()

        nTentativa++

        If LockByName(cLockByNam)

            //Carrega próximo código
            If Empty(Codigo(cIdRotina))
                lOK := .F.
                Exit
            EndIf

            UnlockByName(cLockByNam)
            Exit
        EndIf

        //Caso chegue a 5 tentativas finaliza a rotina (execução automática) OU caso o usuário escolha por finalizar
        If nTentativa == 5
            If IsBlind() .Or. !(FwAlertYesNo(cMensagem, "Atenção!"))
                //help de não ativação com motivo
                Help(Nil, Nil, "Númeração Automatica", Nil, "Não foi possível obter o código único " + cMensagem2 + ".",;
                1, 0, Nil, Nil, Nil, Nil, Nil,;
                {"Tente novamente em instantes. Caso o erro persista contate o administrador do sistema."})
                lOK := .F.
                Exit
            EndIf
            nTentativa := 0
            //Aguarda 1s a cada 5 tentativas
            Sleep(1000)
        EndIf
    End    

Return lOK

/*/{Protheus.doc} Codigo
Busca próximo código válido para uso com base no parâmetro cIdRotina.

@author Rafael Riego
@since  14/05/2026
@param  cIdRotina, character, rotina que está sendo executada (MATA110)
@return character, código a ser usado na inicialização
/*/
Static Function Codigo(cIdRotina As Character) As Character

    Local aArea         As Array
    Local cCodigo       As Character
    Local cCodParam     As Character
    Local cParametro    As Character
    Local lTravaCod     As Logical
    Local nTamNumero    As Numeric

    If cIdRotina == "MATA110"
        aArea       := {SC1->(GetArea()), GetArea()}
        cAliasCod   := "SC1"
        cParametro  := "FS_C011201"
        nTamNumero  := TamSX3("C1_NUM")[1]
        SC1->(DbOrderNickname("GAP1201"))
    EndIf

    If FwSX6Util():ExistsParam(cParametro)
        lTravaCod := .T.

        //Necessário ignorar registros deletados para evitar chave duplicada em tabelas relacionadas
        SET DELETED OFF

        //Caso preenchido verifica se o código existe. Caso não exista começa do 0 novamente
        If !(Empty(cCodParam := GetMV(cParametro))) .And. !((cAliasCod)->(DbSeek(cCodParam)))
            cCodParam := ""
        EndIf

        //Ajuste código inserindo zeros a esquerda quando possível
        If Len(cCodParam) < nTamNumero
            cCodParam := Replicate("0", nTamNumero - Len(AllTrim(cCodParam))) + AllTrim(cCodParam)
        EndIf

        cCodigo := cCodParam

        //Enquanto o código existir continua o laço
        While AlwaysTrue()
            //Se não existir na tabela tenta travar. Caso exista, atualiza a variável cCodParam
            If !((cAliasCod)->(DbSeek(cCodigo := Soma1(cCodigo))))
                //Se não conseguir travar, está em uso. Deve ir para o próximo sem atualziar a variável cCodParam
                If LockByName(cIdRotina + "_" + cCodigo)
                    Exit
                Else
                    //Caso não consiga travar um código não deve atualizar o valor do parâmetro cCodParam
                    lTravaCod := .F.
                EndIf
            ElseIf lTravaCod
                cCodParam := cCodigo
            EndIf
        End

        SET DELETED ON

        //Por questão de performance grava o último código na base para a próxima busca
        PutMV(cParametro, cCodParam)

        __cCodigo := cCodigo
    Else
        Help(Nil, Nil, "Parâmetro", Nil, "Parâmetro 'FS_C011201' não encontrado." + CRLF +;
            "Este parâmetro é necessário para garantir o código unificado entre as filiais.", 1, 0, Nil, Nil, Nil, Nil, Nil,;
            {"Contate um administrador do sistema para que seja possível seguir com o processo."})
    EndIf

    AEval(aArea, {|area| RestArea(area)})

Return cCodigo

/*/{Protheus.doc} F0112003
Retorna código unificado da rotina através da variável static.

@author Rafael Riego
@since  14/05/2026
@param  cIdRotina, character, rotina que está sendo executada (MATA110)
@return character, código a ser usado na inicialização
/*/
User Function F0112003() As Character
Return __cCodigo

/*/{Protheus.doc} F0112004
Retira semaforo do código em uso e zera variável static.

@author Rafael Riego
@since  14/05/2026
@param  cIdRotina, character, rotina que está sendo executada (MATA110)
/*/
User Function F0112004(cIdRotina As Character)

    //Somente se for diferente de vazio = usou inicializor customizado
    If !(Empty(__cCodigo))
        UnlockByName(cIdRotina + "_" + __cCodigo)
        __cCodigo := ""
    EndIf

Return Nil

/*/{Protheus.doc} F0112005
Inicializador padrão dos campos da SC1.

@author Rafael Riego
@since  18/05/2026
@param  nCampo, numeric, 1=C1_XCODCOM; 2=C1_LEGMEMO
/*/
User Function F0112005(nCampo As Numeric) As Character

    Local cIniPadrao    As Character    

    Default nCampo := 1

    cIniPadrao := ""

    If !(IsBlind())
        If nCampo == 1 // C1_XCODCOM
            If Inclui
                cIniPadrao := Space(TamSX3("C1_XCODCOM")[1])
            Else
                cIniPadrao := AllTrim(Posicione("SY1", 1, FwXFilial("SY1") + SC1->C1_XCODCOM, "Y1_NOME"))
            EndIf
        Else // nCampo == 2 - C1_LEGMEMO
            If Inclui .Or. Empty(SC1->C1_XOBSITE)
                cIniPadrao := "BR_BRANCO"
            Else
                cIniPadrao := "BR_VERDE"
            EndIf
        EndIf
    EndIf

Return cIniPadrao
