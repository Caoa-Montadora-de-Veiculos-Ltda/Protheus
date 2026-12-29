#INCLUDE "TOTVS.CH"

/*/{Protheus.doc} J0124501
    Job (Schedule) da classificação automática dos bens componentes - Bens em Andamento (Tipo Ativo "03")
@Project   [CAOA] - MIT031 - ID245 - Classificação automática - Bens em Andamento
@Type      Job function
@Author    FSW - SP
@Version   12.1.2510
@Since     19/11/2026
@param     aParam, array, {empresa, filial} enviados pelo Schedule - um agendamento por filial, como o J02ATF12
@return    Nil
/*/
User Function J0124501(aParam)
    Local cEmpJob   := ""
    Local cFilJob   := ""
    Local lOpenEnv  := .F.

    Default aParam  := {}

    If Type("cEmpAnt") == "U" .or. Type("cFilAnt") == "U"
        If Len(aParam) < 2
            Conout("J0124501 - Schedule sem empresa/filial em aParam. Nada processado.")
            Return
        EndIf
        cEmpJob := aParam[1]
        cFilJob := aParam[2]
        RpcSetEnv(cEmpJob,cFilJob,,,"ATF")
        lOpenEnv := .T.
    Endif

    Begin Sequence
        U_F0124501(lOpenEnv)
    End Sequence

    If lOpenEnv
        RpcClearEnv()
    Endif

Return
