#include "protheus.ch"
/*/{Protheus.doc} ZPECF041
para colocar desconto default no sistema para essas revendas e para as novas que serão cadastradas.

RAIZ CNPJ	GRUPO
29402622	D21
54820774	ELIVEL
16794464	CAOA HMB
00944145	S MOTORS

@author     Sandro Ferreira
@since      31/10/2024
@version    V.03 
@obs        Esta funcionalidade poderá ser utilizada para o faturamento do SIGAPEC
/*/

user function ZPECF041()
    Local cCNPJ         := M->A1_CGC
    local nDesconto   	:= SuperGetMV( "CMV_PEC052"  ,, 40 )  //Parâmetro para indicar o percentual de desconto para as revendas
    
    if SUBSTR(cCNPJ,1,8) $ "29402622|54820774|16794464|00944145"
       M->A1_DESC := nDesconto
    Endif

return .t.
