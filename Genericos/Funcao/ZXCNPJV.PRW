#Include "Protheus.Ch"

/*/{Protheus.doc} ZXCNPJV
    Funcao ativada pelo gatilho A1_XCNPJV
    Esta funcao tem como objetivo retornar o campo A1_NREDUZ da tabela SA1 do CNPJ que foi selecionado no campo A1_XCNPJV
@type user function
@author Victor G. Matos
@since 25/03/2025
@version version
@param 
@return cRet
@example
(examples)
@see (links_or_references)
/*/
User Function ZXCNPJV()

Local cCNPJ := ""
Local cRet  := ""

cCNPJ := M->A1_XCNPJV
DbSelectArea("SA1")
dbSetOrder(3)

If SA1->( dbSeek( xFilial("SA1") + cCNPJ ))
    cRet := SA1->A1_NREDUZ
EndIf

Return cRet
