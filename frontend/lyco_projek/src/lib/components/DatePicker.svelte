<script lang="ts">
	import { Calendar as Cal, Popover } from 'bits-ui';
	import { CalendarDays, ChevronLeft, ChevronRight } from '@lucide/svelte';
	import { parseDate, type DateValue } from '@internationalized/date';

	let {
		value = $bindable(''),
		id = '',
		max = ''
	}: {
		value: string;
		id?: string;
		max?: string;
	} = $props();

	let open = $state(false);

	function toCal(s: string): DateValue | undefined {
		if (!/^\d{4}-\d{2}-\d{2}$/.test(s)) return undefined;
		try {
			return parseDate(s);
		} catch {
			return undefined;
		}
	}

	function maxCal(): DateValue | undefined {
		return max ? toCal(max) : undefined;
	}

	/** Tampil DD/MM/YYYY seperti kebiasaan Indonesia. */
	function fmt(s: string): string {
		const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(s);
		return m ? `${m[3]}/${m[2]}/${m[1]}` : 'Pilih tanggal';
	}
</script>

<Popover.Root bind:open>
	<Popover.Trigger
		{id}
		aria-label="Pilih tanggal (kalender)"
		class="flex h-10 w-full items-center justify-between rounded-xl border border-white/15 bg-[#0F1319] px-3 text-sm text-white hover:border-white/40 focus:border-white/50 focus:outline-none"
	>
		<span class={value ? '' : 'text-white/30'}>{fmt(value)}</span>
		<CalendarDays size={16} class="shrink-0 text-white/50" />
	</Popover.Trigger>
	<Popover.Portal>
		<Popover.Content
			sideOffset={6}
			class="z-[80] rounded-2xl border border-white/10 bg-[#0F1319] p-3 shadow-2xl focus:outline-none"
		>
			<Cal.Root
				value={toCal(value)}
				type="single"
				onValueChange={(v) => {
					if (v && !Array.isArray(v)) {
						value = v.toString();
						open = false;
					}
				}}
				locale="id"
				weekdayFormat="short"
				weekStartsOn={1}
				fixedWeeks
				maxValue={maxCal()}
			>
				{#snippet children({ months, weekdays })}
					<Cal.Header class="flex items-center justify-between pb-2">
						<Cal.PrevButton
							aria-label="Bulan sebelumnya"
							class="inline-flex h-8 w-8 items-center justify-center rounded-lg text-white/60 hover:bg-white/10 hover:text-white"
						>
							<ChevronLeft size={16} />
						</Cal.PrevButton>
						<Cal.Heading class="text-sm font-semibold text-white" />
						<Cal.NextButton
							aria-label="Bulan berikutnya"
							class="inline-flex h-8 w-8 items-center justify-center rounded-lg text-white/60 hover:bg-white/10 hover:text-white"
						>
							<ChevronRight size={16} />
						</Cal.NextButton>
					</Cal.Header>
					{#each months as month, i (i)}
						<Cal.Grid class="border-collapse select-none">
							<Cal.GridHead>
								<Cal.GridRow class="flex">
									{#each weekdays as day (day)}
										<Cal.HeadCell class="w-9 text-center text-[11px] font-medium text-white/40">
											{day.slice(0, 2)}
										</Cal.HeadCell>
									{/each}
								</Cal.GridRow>
							</Cal.GridHead>
							<Cal.GridBody>
								{#each month.weeks as weekDates (weekDates)}
									<Cal.GridRow class="flex">
										{#each weekDates as date (date)}
											<Cal.Cell {date} month={month.value} class="p-0.5 text-center">
												<Cal.Day
													class="inline-flex h-9 w-9 items-center justify-center rounded-lg text-sm text-white/80 transition-colors hover:bg-white/10 data-disabled:pointer-events-none data-disabled:opacity-30 data-outside-month:opacity-30 data-selected:bg-white data-selected:font-bold data-selected:text-[#12151D] data-unavailable:opacity-30 data-unavailable:line-through"
												/>
											</Cal.Cell>
										{/each}
									</Cal.GridRow>
								{/each}
							</Cal.GridBody>
						</Cal.Grid>
					{/each}
				{/snippet}
			</Cal.Root>
		</Popover.Content>
	</Popover.Portal>
</Popover.Root>
