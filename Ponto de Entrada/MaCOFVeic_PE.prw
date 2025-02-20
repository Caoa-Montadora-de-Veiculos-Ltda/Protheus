#Include "Protheus.ch"

/*
=====================================================================================
Programa.: MaCOFVeic
Autor....:
Data.....: Nov/2019
Descricao / Objetivo: PE para alterar o COFINS da MATXFIS - Calculo Reverso
Doc. Origem: GAP
Solicitante: Cliente
Uso......: CAOA Montadora de Veiculos
Obs......:
=====================================================================================
*/
User Function MaCOFVeic()

    Local _aRet := {}

    //ParamIxb[2] - Base do imposto
    //ParamIxb[3] - Alíquota do imposto
    //ParamIxb[4] - Valor do Imposto

    //If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
    //GAP351 - Fontes com código da Empresa fixos	
	If U_ZGENUSER( /*RetCodUsr()*/ ,"MACOFVEIC_X1" ,/*.T.*/, .t. )	
        _aRet       := U_CMVVEI02(ProcName())
    Else
        //Retorna os valores padrões quando Barueri
        _aRet       :={ParamIxb[2], ParamIxb[3], ParamIxb[4]}
    EndIf

Return(_aRet)

