#INCLUDE "TOTVS.CH"

/*/{Protheus.doc} J02ATF12
    Função que realiza a consulta dos ativos a classificar
@Project   [CAOA] - Classificação de ativo de forma automática
@Type      Job function
@Author    FSW - SP
@Version   12.2410
@Since     21/04/2026
@return    Nil
@Historic  Melhorias na performance e tratamento de erros
            12.2410 - 21/04/2026 - FSW - SP
/*/
User Function J02ATF12(aParam)
    Local cEmpJob   := aParam[1]
    Local cFilJob   := aParam[2]
    Local lOpenEnv  := .F.

    If Type("cEmpAnt") == "U" .or. Type("cFilAnt") == "U"
        //RpcSetType( 3 ) ==> PCCRFO - 13/11/2026 - Chamado 000963
        RpcSetEnv(cEmpJob,cFilJob,,,"ATF") //,"U_J02ATF12")
        lOpenEnv := .T.
    Endif 

    Begin Sequence
        U_F02ATF12(lOpenEnv)      
    End Sequence

    If lOpenEnv
        RpcClearEnv()
    Endif

Return
