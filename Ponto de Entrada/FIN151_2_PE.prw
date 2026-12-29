#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} FIN151_2
Ponto de entrada do FINA151 (Instrucao de Cobranca - Prorrogacao
e Cancelamento).

Grava em E1_INSTR1 o codigo da ultima instrucao bancaria enviada
ao banco, conforme especificacao MIT044 - ID213 (Controle de
Remessa e Retorno Bancario de Titulos no Contas a Receber).

Disparado dentro do loop de titulos do FINA151, logo apos a
confirmacao de que o registro de instrucao (FI2) foi gerado
com sucesso (FI2_GERADO = "1").

Nesse ponto o SE1 ja esta posicionado no titulo corrente,
processado pelo fonte padrao (mesmo registro usado no Replace
padrao de E1_OCORREN, algumas linhas acima no fonte original).
O FI2 tambem esta posicionado no registro de instrucao que
acabou de ser processado, de onde se le o codigo de ocorrencia
efetivamente enviado (FI2_OCORR).

Codigos mapeados (Tabela CNAB 400 Bradesco, banco 237):
    "02" - Pedido de Baixa            (Cancelamento/baixa do titulo)
    "06" - Alteracao de Vencimento    (Prorrogacao do titulo)

Demais codigos (03 - Protesto Falimentar, 04/05 - Abatimento)
estao fora do escopo confirmado com o analista funcional
(Eder Celestino, MIT044) e nao sao tratados aqui.

@type       Ponto de Entrada
@author     Wanderley M Silva
@since      15/09/2026
@version    1.0
@see        MIT044 - ID213, pag. 8, 24 e 26

@history    15/09/2026; Wanderley M Silva; Criacao - E1_INSTR1 baixa/prorrogacao
/*/
User Function FIN151_2()

Local lRet      := .T.
Local cCodOcorr := AllTrim(FI2->FI2_OCORR)
Local cCodInst  := ""

    Do Case
        Case cCodOcorr == "02"   // Pedido de Baixa / Cancelamento
            cCodInst := "02"
        Case cCodOcorr == "06"   // Alteracao de Vencimento / Prorrogacao
            cCodInst := "06"
    EndCase

    If !Empty(cCodInst) .And. SE1->(FieldPos("E1_INSTR1")) > 0
        RecLock("SE1", .F.)
        SE1->E1_INSTR1 := cCodInst
        SE1->(MsUnLock())
    EndIf

    U_C68UPZ20(SE1->E1_FILIAL, SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, cCodInst, '7')

Return lRet
