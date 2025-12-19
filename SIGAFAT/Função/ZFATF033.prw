/*/{Protheus.doc} ZFATF033
Função para a leitura do arquivo .txt "Retorno do Faturamento" (ENVIADO PELA SAFRA) - Projeto Floor Plan - CAOA
@type user function
@author Victor Gisoldi Matos
@since 19/12/2025
@version 1.0
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example
    MMMM_DDMMAAAA_SSSSS_RET
    MMMM = código da montadora no sistema Floor Plan
    DDMMAAAA = data da posição de limite
    SSSSS = número sequencial do lote
@see Manual técnico Floor Plan
/*/
User Function ZFATF033(_lJob)

Return return_var
