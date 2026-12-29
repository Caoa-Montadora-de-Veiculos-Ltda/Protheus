#Include 'Totvs.ch'
/*/{Protheus.doc} F565TOK
Ponto de entrada que permite validar a o processo de liquidação. É chamado após as validação padrão da rotina.
@type user function
@author Denis Rodrigues
@since 03/08/2026
@history 28/08/2026	,Plinio Ribeiro	,Comentado MIT031 ID001
@version version
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example (examples)
@see https://tdn.totvs.com/pages/releaseview.action?pageId=645688029
/*/ 
User Function F565TOK()

    Local lRet := .T.  

    /* 
	+----------------------------------------+
	| Denis Rodrigues - 03/08/2026 - GAP001  |
	| Função para verificar o vencimento do  |
	| Titulo não permitindo que o numero de  |
	| dias seja maior que o informado em     |
	| parametro                              |
	+----------------------------------------+ */
    //lRet := U_F0100110(nil,nil)

Return(lRet)
