#Include "TOTVS.ch"
#Include "FWMVCDEF.ch"

Static __cCodigo    := ""

/*/{Protheus.doc} F0113101
Altera o inicializador padrão das rotinas CNTA300 (Contrato) e CNTA121 (Medição).

@author Rafael Riego
@since  16/04/2026
@param  cIdRotina, character, rotina que está sendo executada (CNTA300 ou CNTA121)
@param  oModel, object, modelo de dados (CN9 ou CND)
@return logical, se permite ou não ativar o modelo de dados
/*/
User Function F0113101(cIdRotina As Character, oModel As Object) As Logical

    Local cIdCampo      As Character
    Local cIdModelo     As Character
    Local cLockByNam    As Character
    Local cMensagem     As Character
    Local cMensagem2    As Character
    Local lOK           As Logical
    Local nTentativa    As Numeric
    Local oStructSub    As Object

    nTentativa  := 0
    lOK         := .T.
    cMensagem   := "Não foi possível obter numeração única "

    If cIdRotina == "CNTA300"
        cIdModelo   := "CN9MASTER"
        cIdCampo    := "CN9_NUMERO"
        cLockByNam  := "CNTA300_UNICOD"
        cMensagem2  := "do Contrato"
    Else //CNTA121
        cIdModelo   := "CNDMASTER"
        cIdCampo    := "CND_NUMMED"
        cLockByNam  := "CNTA121_UNICOD"
        cMensagem2  := "da Medição"    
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

            oStructSub := oModel:GetModel(cIdModelo):GetStruct()
            //Altera inicializador padrão
            oStructSub:SetProperty(cIdCampo, MODEL_FIELD_INIT,;
                FwBuildFeature(STRUCT_FEATURE_INIPAD, "U_F0113102('" + cIdRotina + "')"))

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
@since  17/04/2026
@param  cIdRotina, character, rotina que está sendo executada (CNTA300 ou CNTA121)
@return character, código a ser usado na inicialização
/*/
Static Function Codigo(cIdRotina As Character) As Character

    Local aArea         As Array
    Local cCodigo       As Character
    Local cCodParam     As Character
    Local cParametro    As Character
    Local lTravaCod     As Logical
    Local nTamNumero    As Numeric

    If cIdRotina == "CNTA300"
        aArea       := {CN9->(GetArea()), GetArea()}
        cAliasCod   := "CN9"
        cParametro  := "FS_C011311"
        nTamNumero  := TamSX3("CN9_NUMERO")[1]
        CN9->(DbOrderNickname("GAP1311"))
    Else //CNTA121
        aArea       := {CND->(GetArea()), GetArea()}
        cAliasCod   := "CND"
        cParametro  := "FS_C011312"
        nTamNumero  := TamSX3("CND_NUMMED")[1]
        CND->(DbOrderNickname("GAP1312"))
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
        Help(Nil, Nil, "Parâmetro", Nil, "Parâmetro 'FS_C011311' não encontrado." + CRLF +;
            "Este parâmetro é necessário para garantir o código unificado entre as filiais.", 1, 0, Nil, Nil, Nil, Nil, Nil,;
            {"Contate um administrador do sistema para que seja possível seguir com o processo."})
    EndIf

    AEval(aArea, {|area| RestArea(area)})

Return cCodigo

/*/{Protheus.doc} F0113102
Retorna código unificado da rotina através da variável static.

@author Rafael Riego
@since  17/04/2026
@param  cIdRotina, character, rotina que está sendo executada (CNTA300 ou CNTA121)
@return character, código a ser usado na inicialização
/*/
User Function F0113102() As Character
Return __cCodigo

/*/{Protheus.doc} F0113103
Retira semaforo do código em uso e zera variável static.

@author Rafael Riego
@since  28/04/2026
@param  cIdRotina, character, rotina que está sendo executada (CNTA300 ou CNTA121)
/*/
User Function F0113103(cIdRotina As Character)

    //Somente se for diferente de vazio = usou inicializor customizado
    If !(Empty(__cCodigo))
        UnlockByName(cIdRotina + "_" + __cCodigo)
        __cCodigo := ""
    EndIf

Return Nil
