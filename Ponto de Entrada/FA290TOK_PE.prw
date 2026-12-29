#Include "Totvs.ch"
/*/{Protheus.doc} FA290TOK
Validação no botão de salvar na tela de seleção da condição de pagamento na rotina de Faturas a Pagar
@type user function
@author Denis Rodrigues
@since 04/08/2026
@history 28/08/2026	,Plinio Ribeiro	,Comentado MIT031 ID001
@version version
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example(examples)
@see https://tdn.totvs.com/display/public/mp/FA290TOK+-+Valida+dados+da+fatura+--+11970
/*/
User Function FA290TOK()

    Local lOK := .T.

    /* 
	+----------------------------------------+
	| Denis Rodrigues - 03/08/2026 - GAP001  |
	| Função para verificar o vencimento do  |
	| Titulo não permitindo que o numero de  |
	| dias seja maior que o informado em     |
	| parametro                              |
	+----------------------------------------+ */
    //lOK := U_F0100110(nil,nil)

Return( lOK )
