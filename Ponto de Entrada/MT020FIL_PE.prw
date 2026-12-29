#Include 'Protheus.ch'

//-----------------------------------------------------------------------------
/*/{Protheus.doc} MT020FIL
Ponto de Entrada na rotina MATA020 (Fornecedores) para adicionar campos 
customizados ao Grid de Bancos (Tabela FIL).

@type User Function
@author Wandrlrey M Silva
@since 17/11/2025
@version 1.0
@return aRet, Array, Contendo string com campos e flag de validação.
/*/
//-----------------------------------------------------------------------------
User Function MT020FIL()
Return( {"|FIL_CNPJCT", 1})
