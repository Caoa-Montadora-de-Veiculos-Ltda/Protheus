#Include "Protheus.ch"

/*
=====================================================================================
Programa.:              MaIPIVeic
Autor....:              
Data.....:              Nov/2019
Descricao / Objetivo:   PE para alterar o IPI MATXFIS - Calculo Reverso
Doc. Origem:            GAP
Solicitante:            Cliente
Uso......:              CAOA Montadora de Veiculos
Obs......:              
=====================================================================================
*/
User Function MaIPIVeic()
Local _aRet := {}
Local _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
Local _cGrpPec  := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))

//ParamIxb[2] - Base do imposto
//ParamIxb[3] - Alíquota do imposto
//ParamIxb[4] - Valor do Imposto

    //Executa o p.e. somente para Anapolis.
    //If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
	If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474	
        _aRet := U_CMVVEI02(ProcName())
    //Else
	ElseIf ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474
        //Retorna os valores padrões quando Barueri
        _aRet := {ParamIxb[2],ParamIxb[3] ,ParamIxb[4]}
    EndIf

Return(_aRet)
