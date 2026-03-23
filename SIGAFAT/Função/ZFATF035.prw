#Include "Protheus.Ch"
#Include "Totvs.Ch"
#include 'parmtype.ch'
#include "TBICONN.CH"
#include 'TOPCONN.CH'

/*/{Protheus.doc} ZFATF035
    Função para o envio do arquivo .txt "Arquivo de Faturamento" (ENVIADO PELA CAOA) - Projeto Floor Plan - CAOA
    @type user function
    @author Victor Gisoldi Matos
    @since 19/12/2025
    @version 1.0
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
        MMMM_DDMMAAAA_SSSSS
        MMMM = código da montadora no sistema Floor Plan
        DDMMAAAA = data da posição de limite
        SSSSS = número sequencial do lote
        
    @see Manual técnico Floor Plan
/*/
User Function ZFATF035(_lJob)

// Busca NFs faturadas e transmitidas para a SEFAZ, mas que ainda não foram enviadas para a SAFRA

// Busca o XML da NF-e

// Gerar o arquivo .txt conforme layout definido pela SAFRA

// Salvar o XML no mesmo diretório do arquivo .txt

Return

/*

Exemplo de linha do arquivo de faturamento a ser enviado pela CAOA para a SAFRA:

164542801000161CAOA FUNDO DE INVESTIMENTO EM DIREITO CR03471344000177CAOA MONTADORA DE VEÍCULOS LTDA         117032026000010000117110400000106723468000190GUIMA VEICULOS LTDA                     10006888825522603034713440001775500500068888214649514251603202600068888251CHERY          T17W5L4FPC708TRYGRB                                         95PBFK31DVB092961          2026202700001070693300001

*/
