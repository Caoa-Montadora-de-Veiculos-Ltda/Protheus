#Include "Totvs.ch"
/*/{Protheus.doc} CT030GRA
O ponto de entrada CT030GRA é utilizado para gravar campos personalizados, mantendo a compatibilidade 
entre as tabelas SI3 e CTT durante o processo de alteração. Esse ponto de entrada permite que os dados 
customizados sejam devidamente armazenados e sincronizados entre as tabelas, possibilitando a atualização 
de informações específicas do usuário no cadastro do plano de contas.
@type user function
@author Denis ROdrigues
@since 21/08/2026
@version version
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example(examples)
@see https://tdn.totvs.com/display/public/PROT/PE+CT030GRA
/*/
User Function CT030GRA()

    Local aArea := FWGetArea()
    /* 
    +------------------------------------+
    | Denis Rodrigues - 21/08/2026       |	
    | GAP 232 - Integração Patrimonial   |
    | Trecho para gravação dos campos de |
    | controle de integração Centro Custo|
    +------------------------------------+ */
    If ALTERA             
        CTT->CTT_XCTRRM := "A"
        CTT->CTT_XDATRM := CtoD("//")
    EndIf 

    FWRestArea( aArea )

Return
