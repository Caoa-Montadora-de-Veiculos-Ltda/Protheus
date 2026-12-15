#Include "totvs.ch"
 
/*/{Protheus.doc} User Function WMSVLINV
    Ponto de entrada usado para indicar se as validações de saldos balanceados deverão ser realizadas
    na criação do mestre de inventario
   
    @return Booleano - Quando retornar falso indica que não deve efetuar as validações 
    /*/

User Function WMSVLINV()

	//Local cLocal    := PARAMIXB[1]
	//Local cEndereco := PARAMIXB[2]
	//Local cProduto  := PARAMIXB[3]
	//Local cTipInv   := PARAMIXB[4]
	Local lRet      := .T.

    // Manipule o retorno para impedir ou não as validações do WMS
    lRet := .F.
 
Return lRet
