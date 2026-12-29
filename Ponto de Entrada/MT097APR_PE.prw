#include "TOTVS.ch"

/*
=======================================================================================
Programa.:              MT097APR
Autor....:              CAOA - Fagner Ferraz Barreto
Data.....:              06/07/2020
Descricao / Objetivo:   PE acionado para a aprovação total do pedido de compra
Atualização:            30/09/2026 - Fonte comentado. E-mail para Fornecedor disparado através do ponto de entrada MT094END.
=======================================================================================
*/
User Function MT097APR()
  
    // variável estática para controlar a execução
    //Static cUltProc     :=  ""
    //Local cChaveAtual   :=  ""

    ///*
    //Para impedir que o ponto de entrada MT097APR execute mais de uma vez por transação ou chamada na 
    //rotina MATA097 (ou MATA094), foi criando um mecanismo de controle de execução (travamento lógico) 
    //utilizando uma variável estática (Static) dentro do próprio código ADVPL do ponto de entrada.
    //*/

    //// Supondo que você use um identificador único, como o número do documento/pedido atual (ex: SC7->C7_NUM ou SCR)
    //// Ajuste conforme o alias posicionado no momento da execução
    //If Type("SC7->C7_NUM") == "C"
    //    cChaveAtual := SC7->C7_FILIAL+SC7->C7_NUM
    //EndIf

    //// Se já rodou para este mesmo registro nesta sessão/pilha, encerra a execução
    //If cUltProc == cChaveAtual
    //    Return
    //EndIf

    ////--Realiza o envio do PC por e-mail
    //If (FindFunction("U_ZCOMF029") .and. !FWIsInCallStack("POST")) .or. FWIsInCallStack("POST")
    //   U_ZCF029EMAI()
    //EndIf

    //// Marca este registro como processado
    //cUltProc := cChaveAtual

Return
