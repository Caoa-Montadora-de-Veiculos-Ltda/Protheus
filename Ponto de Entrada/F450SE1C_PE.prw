#INCLUDE "TOTVS.CH"

/*/{Protheus.doc} F450SE1C
    O ponto de entrada F450SE1C sera utilizado para gravacoes complementares 
    no arquivo SE1; nao necessita retorno e nao passa nenhum parametro.
@author Ronaldo Dantas
@since 24/07/2025
@Return Nil
/*/
User Function F450SE1C()
    //Declarando variaveis
    Local aArea As array

    //Atribuindo valor nas variáveis
    aArea   := FWGetArea()

    //Verifica se o registro está desbloqueado
    If SE1->(SimpleLock())
        If !Empty(SE1->E1_BAIXA)
            RecLock("SE1",.F.)
                SE1->E1_BAIXA   := CtoD(" / / ")
            SE1->(MsUnlock())     
        EndIf    
    EndIf

    FWRestArea(aArea)    

Return
