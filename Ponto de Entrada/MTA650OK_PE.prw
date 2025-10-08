#include 'protheus.ch'
#include 'parmtype.ch'

/*/{Protheus.doc} MTA650OK
 Usado para inibir dialogo confirmando criação de OPs intermediárias e SCs.
				  .F. Para não gerar OPs e SCs (equivalente ao botão Não)
				  .T. (equivalente ao botão Sim) para gerar.
@type function
@version  12.1.2410
@author Dione Oliveira
@since 29/09/2025
@return lRet
/*/
User Function MTA650OK

	Local lRet := .T.

Return lRet
